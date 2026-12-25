// Copyright (C) 2026 Fiber
//
// All rights reserved. This script, including its code and logic, is the
// exclusive property of Fiber. Redistribution, reproduction,
// or modification of any part of this script is strictly prohibited
// without prior written permission from Fiber.
//
// Conditions of use:
// - The code may not be copied, duplicated, or used, in whole or in part,
//   for any purpose without explicit authorization.
// - Redistribution of this code, with or without modification, is not
//   permitted unless expressly agreed upon by Fiber.
// - The name "Fiber" and any associated branding, logos, or
//   trademarks may not be used to endorse or promote derived products
//   or services without prior written approval.
//
// Disclaimer:
// THIS SCRIPT AND ITS CODE ARE PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT. IN NO EVENT SHALL
// Fiber BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING BUT NOT LIMITED TO LOSS OF USE,
// DATA, PROFITS, OR BUSINESS INTERRUPTION) ARISING OUT OF OR RELATED TO THE USE
// OR INABILITY TO USE THIS SCRIPT, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// Unauthorized copying or reproduction of this script, in whole or in part,
// is a violation of applicable intellectual property laws and will result
// in legal action.

/// A line of a `.env` file that does not follow its syntax.
final class EnvFileException implements Exception {
  /// What is wrong, and how to write it.
  final String message;

  /// The number of the line, from 1.
  final int line;

  /// The refusal of the line [line] for [message].
  const EnvFileException({required this.message, required this.line});

  @override
  String toString() => 'line $line: $message';
}

/// A key of a `.env` file and its value, as the line [line] sets it.
final class EnvEntry {
  /// The key, such as `API_URL`.
  final String key;

  /// The value, without its quotes and with its escapes read.
  final String value;

  /// The number of the line, from 1.
  final int line;

  /// The entry of the line [line] that sets [key] to [value].
  const EnvEntry({required this.key, required this.value, required this.line});
}

/// The keys of a `.env` file and their values.
///
/// Each line is empty, a comment that starts with `#`, or `KEY=value`,
/// with an optional `export ` before the key:
///
/// ```sh
/// # The server of the app.
/// API_URL=https://api.example.com
/// export RETRIES=3
/// GREETING="Hello\nWorld" # a comment
/// PATTERN='a\d+'
/// ```
///
/// A key is made of letters, digits and `_`, and does not start with a
/// digit. Spaces around the `=` are ignored. A value without quotes ends at
/// the end of the line, or at a `#` that follows a space, and loses its
/// spaces at both ends. A value in single quotes is kept as it is written.
/// A value in double quotes reads `\n`, `\r`, `\t`, `\"` and `\\`. A value
/// spans one line, and `$NAME` is kept as it is written.
final class EnvFile {
  /// The entries, by key.
  final Map<String, EnvEntry> entries;

  const EnvFile._(this.entries);

  /// The entries of [text], the content of a `.env` file, whose lines end
  /// with `\n`, `\r\n` or a lone `\r`.
  ///
  /// It throws an [EnvFileException] on the first line that is not empty, a
  /// comment or `KEY=value`, and on a key set twice. Its message names the
  /// line and the key, never the value, which may be a secret.
  factory EnvFile.parse(String text) {
    final entries = <String, EnvEntry>{};
    final lines = (text.startsWith('﻿') ? text.substring(1) : text).split(RegExp('\r\n|\r|\n'));
    for (var index = 0; index < lines.length; index++) {
      final entry = _entryOf(line: lines[index], number: index + 1);
      if (entry == null) continue;
      final previous = entries[entry.key];
      if (previous != null) {
        throw EnvFileException(
          message: '${entry.key} is already set on line ${previous.line}: keep one of the two lines.',
          line: entry.line,
        );
      }
      entries[entry.key] = entry;
    }
    return EnvFile._(entries);
  }

  /// The entry of [key], or null when the file does not set it.
  EnvEntry? operator [](String key) => entries[key];

  /// Whether [key] can be a key of a `.env` file: letters, digits and `_`,
  /// not starting with a digit.
  static bool isKey(String key) => _key.hasMatch(key);

  static final RegExp _key = RegExp(r'^[A-Za-z_][A-Za-z0-9_]*$');

  static EnvEntry? _entryOf({required String line, required int number}) {
    var rest = line.trim();
    if (rest.isEmpty || rest.startsWith('#')) return null;
    final export = RegExp(r'^export\s+').firstMatch(rest);
    if (export != null) rest = rest.substring(export.end);
    final equals = rest.indexOf('=');
    if (equals < 0) {
      throw EnvFileException(
        message: 'the line is not KEY=value: write the key, =, then its value, such as API_URL=https://example.com.',
        line: number,
      );
    }
    final key = rest.substring(0, equals).trimRight();
    if (!isKey(key)) {
      throw EnvFileException(
        message:
            'the text before = is not a key: write it with letters, digits and _, not starting with a digit, such '
            'as API_URL.',
        line: number,
      );
    }
    final value = _valueOf(key: key, raw: rest.substring(equals + 1), line: number);
    return EnvEntry(key: key, value: value, line: number);
  }

  /// The value of [key] from [raw], what follows the `=` of the line [line].
  static String _valueOf({required String key, required String raw, required int line}) {
    final text = raw.trimLeft();
    if (text.startsWith("'")) {
      final close = text.indexOf("'", 1);
      if (close < 0) {
        throw EnvFileException(
          message: "the value of $key opens a ' that does not close on its line: add the closing '.",
          line: line,
        );
      }
      _checkAfterQuote(key: key, text: text.substring(close + 1), line: line);
      return text.substring(1, close);
    }
    if (text.startsWith('"')) return _doubleQuoted(key: key, text: text, line: line);
    final comment = RegExp(r'\s#').firstMatch(raw);
    return (comment == null ? raw : raw.substring(0, comment.start)).trim();
  }

  static String _doubleQuoted({required String key, required String text, required int line}) {
    final value = StringBuffer();
    var index = 1;
    while (index < text.length) {
      final char = text[index];
      if (char == '"') {
        _checkAfterQuote(key: key, text: text.substring(index + 1), line: line);
        return value.toString();
      }
      if (char != r'\') {
        value.write(char);
        index++;
        continue;
      }
      final escaped = index + 1 < text.length ? text[index + 1] : '';
      value.write(switch (escaped) {
        'n' => '\n',
        'r' => '\r',
        't' => '\t',
        '"' => '"',
        r'\' => r'\',
        _ => throw EnvFileException(
          message:
              '\\$escaped in the value of $key is not an escape: write \\n, \\r, \\t, \\" or \\\\ in double '
              'quotes, or put the value in single quotes to keep it as it is.',
          line: line,
        ),
      });
      index += 2;
    }
    throw EnvFileException(
      message: 'the value of $key opens a " that does not close on its line: add the closing ".',
      line: line,
    );
  }

  static void _checkAfterQuote({required String key, required String text, required int line}) {
    final rest = text.trim();
    if (rest.isEmpty || rest.startsWith('#')) return;
    throw EnvFileException(
      message:
          'the value of $key goes on after its closing quote: put it inside the quotes, or start a comment with '
          '#.',
      line: line,
    );
  }
}
