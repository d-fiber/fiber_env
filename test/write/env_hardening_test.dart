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

import 'dart:convert';

import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:fiber_env/src/builder/read/env_file.dart';
import 'package:fiber_env/src/builder/spec/env_class_spec.dart';
import 'package:fiber_env/src/builder/write/env_value_code.dart';
import 'package:test/test.dart';

const EnvTypeSpec _int = EnvTypeSpec(kind: EnvValueKind.integer, itemCode: 'int');
const EnvTypeSpec _ints = EnvTypeSpec(kind: EnvValueKind.integer, itemCode: 'int', isList: true);
const EnvTypeSpec _num = EnvTypeSpec(kind: EnvValueKind.number, itemCode: 'num');
const EnvTypeSpec _mode = EnvTypeSpec(
  kind: EnvValueKind.enumValue,
  itemCode: 'Mode',
  enumValues: <String>['debug', 'release'],
);

const String _secret = 'sk_live_0123456789abcdef';

/// The text that [code], a literal of Dart, holds.
String _literalValue(String code) {
  final unit = parseString(content: 'const x = $code;').unit;
  final declaration = unit.declarations.single as TopLevelVariableDeclaration;
  return (declaration.variables.variables.single.initializer! as SimpleStringLiteral).value;
}

/// The message of what [action] throws.
String _messageOf(void Function() action) {
  try {
    action();
  } on EnvValueException catch (error) {
    return error.message;
  } on EnvFileException catch (error) {
    return error.message;
  }
  return '';
}

void main() {
  group('whole numbers past 64 bits', () {
    for (final value in <String>['0xFFFFFFFFFFFFFFFF', '0x8000000000000000', '-0x8000000000000001']) {
      test('$value is refused for an int and a num rather than wrapped', () {
        // Act
        String asInt() => envValueCode(type: _int, value: value);
        String asNum() => envValueCode(type: _num, value: value);

        // Assert
        expect(asInt, throwsA(isA<EnvValueException>()));
        expect(asNum, throwsA(isA<EnvValueException>()));
      });
    }

    test('the bounds of 64 bits are kept', () {
      // Act
      final codes = <String>[
        '0x7FFFFFFFFFFFFFFF',
        '-0x8000000000000000',
        '9223372036854775807',
      ].map((value) => envValueCode(type: _int, value: value));

      // Assert
      expect(codes, <String>['9223372036854775807', '-9223372036854775808', '9223372036854775807']);
    });
  });

  group('texts in the part', () {
    for (final MapEntry(key: name, value: rune) in <String, int>{
      'a right-to-left override': 0x202E,
      'a left-to-right isolate': 0x2066,
      'a line separator': 0x2028,
      'a next line': 0x85,
      'a zero width space': 0x200B,
      'a byte order mark': 0xFEFF,
      'a lone surrogate': 0xD800,
    }.entries) {
      test('$name is escaped', () {
        // Arrange
        final text = 'admin${String.fromCharCode(rune)}user';

        // Act
        final code = envStringCode(text);

        // Assert
        expect(code, "'admin\\u{${rune.toRadixString(16)}}user'");
      });
    }

    test('letters, accents and emoji are kept as they are', () {
      // Act
      final code = envStringCode('é ü 漢 😀');

      // Assert
      expect(code, "'é ü 漢 😀'");
    });

    test('2 000 seeded texts read back the same from their code saved as UTF-8', () {
      // Arrange
      var seed = 162;
      int next(int bound) {
        seed = (seed * 1103515245 + 12345) & 0x7fffffff;
        return seed % bound;
      }

      const pool = <int>[0, 9, 10, 13, 0x24, 0x27, 0x5C, 0x7B, 0x7F, 0x85, 0xE9, 0x202E, 0xD800, 0xDC00, 0xFFFF];
      final failures = <String>[];

      // Act
      for (var round = 0; round < 2000; round++) {
        final units = <int>[for (var index = 0; index < 1 + next(6); index++) pool[next(pool.length)]];
        final text = String.fromCharCodes(units);
        final code = utf8.decode(utf8.encode(envStringCode(text)));
        if (_literalValue(code) != text) failures.add(units.map((unit) => unit.toRadixString(16)).join(' '));
      }

      // Assert
      expect(failures, isEmpty);
    });
  });

  group('messages', () {
    test('a value that does not parse is refused without the value', () {
      // Act
      final scalar = _messageOf(() => envValueCode(type: _int, value: _secret));
      final item = _messageOf(() => envValueCode(type: _ints, value: '1,$_secret'));
      final choice = _messageOf(() => envValueCode(type: _mode, value: _secret));

      // Assert
      expect(<String>[scalar, item, choice], everyElement(isNot(contains(_secret))));
      expect(item, startsWith('item 2 is not an int'));
    });

    test('a line of the file that does not parse is refused without its content', () {
      // Act
      final messages = <String>[
        _messageOf(() => EnvFile.parse('A=1\n$_secret\n')),
        _messageOf(() => EnvFile.parse('$_secret+/=1\n')),
        _messageOf(() => EnvFile.parse('A="x" $_secret\n')),
        _messageOf(() => EnvFile.parse("A='x' $_secret\n")),
      ];

      // Assert
      expect(messages, everyElement(isNotEmpty));
      expect(messages, everyElement(isNot(contains(_secret))));
    });
  });
}
