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

import 'package:fiber_env/src/builder/spec/env_class_spec.dart';

/// A value of a `.env` file that does not read as the type of its field.
///
/// Its message says what is wrong without the value, which may be a secret
/// that would otherwise end up in the logs of the build.
final class EnvValueException implements Exception {
  /// Why, such as `the value is not an int`.
  final String message;

  /// The refusal of a value for [message].
  const EnvValueException(this.message);

  @override
  String toString() => message;
}

/// [value] read as [type], written as a constant of Dart: `'text'`, `42`,
/// `Mode.debug` or `<int>[1, 2]`.
///
/// A list is read from items separated by commas, each without the spaces
/// at its ends, and an empty value is an empty list. It throws an
/// [EnvValueException] when [value], or one of its items, does not read as
/// [type].
String envValueCode({required EnvTypeSpec type, required String value}) {
  if (!type.isList) return _itemCode(type: type, value: value);
  if (value.trim().isEmpty) return '<${type.itemCode}>[]';
  final items = value.split(',');
  final codes = <String>[];
  for (var index = 0; index < items.length; index++) {
    final item = items[index].trim();
    if (item.isEmpty) {
      throw EnvValueException('item ${index + 1} is empty: remove the extra comma, or write the value of the item.');
    }
    codes.add(_itemCode(type: type, value: item, item: index + 1));
  }
  return '<${type.itemCode}>[${codes.join(', ')}]';
}

/// [text] as a literal of Dart in single quotes.
///
/// Every character that is invisible, changes the direction of the text,
/// breaks a line, or is half of a surrogate pair is written as `\u{...}`,
/// so that the part reads as it compiles and survives being saved as
/// UTF-8.
String envStringCode(String text) {
  final code = StringBuffer("'");
  for (final rune in text.runes) {
    code.write(switch (rune) {
      0x5C => r'\\',
      0x27 => r"\'",
      0x24 => r'\$',
      0x0A => r'\n',
      0x0D => r'\r',
      0x09 => r'\t',
      _ when _isEscaped(rune) => '\\u{${rune.toRadixString(16)}}',
      _ => String.fromCharCode(rune),
    });
  }
  return (code..write("'")).toString();
}

/// Whether [rune] is a control, invisible, direction or line character, or
/// a lone surrogate, which a literal writes escaped.
bool _isEscaped(int rune) =>
    rune < 0x20 ||
    (rune >= 0x7F && rune <= 0x9F) ||
    rune == 0xAD ||
    rune == 0x061C ||
    rune == 0x180E ||
    (rune >= 0x200B && rune <= 0x200F) ||
    (rune >= 0x2028 && rune <= 0x202E) ||
    (rune >= 0x2060 && rune <= 0x206F) ||
    (rune >= 0xD800 && rune <= 0xDFFF) ||
    rune == 0xFEFF ||
    (rune >= 0xFFF9 && rune <= 0xFFFB);

/// [value] as the code of a finite double, or null when it is not one.
String? envDoubleCode(double value) => value.isFinite ? '$value' : null;

String _itemCode({required EnvTypeSpec type, required String value, int? item}) {
  final code = switch (type.kind) {
    EnvValueKind.string => envStringCode(value),
    EnvValueKind.integer => _intCode(value),
    EnvValueKind.decimal => _doubleCode(value),
    EnvValueKind.number => _intCode(value) ?? _doubleCode(value),
    EnvValueKind.boolean => value == 'true' || value == 'false' ? value : null,
    EnvValueKind.enumValue => type.enumValues.contains(value) ? '${type.itemCode}.$value' : null,
  };
  if (code != null) return code;
  final where = item == null ? 'the value' : 'item $item';
  throw EnvValueException(switch (type.kind) {
    EnvValueKind.enumValue => '$where is not a value of ${type.itemCode}: write one of ${type.enumValues.join(', ')}.',
    EnvValueKind.boolean => '$where is not a bool: write true or false.',
    EnvValueKind.decimal ||
    EnvValueKind.number => '$where is not ${type.kind.description}: write a finite number, such as 1.5 or -2e3.',
    _ => '$where is not ${type.kind.description}: write a whole number, such as 42, -3 or 0x1F.',
  });
}

/// [value] as the code of an `int`, or null when it is not one or does not
/// fit in 64 bits: `int.parse` wraps `0xFFFFFFFFFFFFFFFF` to `-1`.
String? _intCode(String value) {
  final parsed = int.tryParse(value);
  if (parsed == null || BigInt.tryParse(value) != BigInt.from(parsed)) return null;
  return '$parsed';
}

String? _doubleCode(String value) {
  final parsed = double.tryParse(value);
  return parsed == null ? null : envDoubleCode(parsed);
}
