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
import 'package:fiber_env/src/builder/write/env_value_code.dart';
import 'package:test/test.dart';

const EnvTypeSpec _string = EnvTypeSpec(kind: EnvValueKind.string, itemCode: 'String');
const EnvTypeSpec _int = EnvTypeSpec(kind: EnvValueKind.integer, itemCode: 'int');
const EnvTypeSpec _double = EnvTypeSpec(kind: EnvValueKind.decimal, itemCode: 'double');
const EnvTypeSpec _num = EnvTypeSpec(kind: EnvValueKind.number, itemCode: 'num');
const EnvTypeSpec _bool = EnvTypeSpec(kind: EnvValueKind.boolean, itemCode: 'bool');
const EnvTypeSpec _mode = EnvTypeSpec(
  kind: EnvValueKind.enumValue,
  itemCode: 'config.Mode',
  enumValues: <String>['debug', 'release'],
);

Matcher _refusal(String message) =>
    throwsA(isA<EnvValueException>().having((error) => error.message, 'message', message));

void main() {
  group('envValueCode', () {
    test('writes a String as a literal, escaped', () {
      // Act
      final code = envValueCode(type: _string, value: "It's \$5 \\ \n\u0001");

      // Assert
      expect(code, r"'It\'s \$5 \\ \n\u{1}'");
    });

    test('writes an int in decimal, from a sign or 0x', () {
      // Act
      final codes = <String>['42', '-3', '+7', '0x1F'].map((value) => envValueCode(type: _int, value: value));

      // Assert
      expect(codes, <String>['42', '-3', '7', '31']);
    });

    test('writes a double with its decimal point', () {
      // Act
      final codes = <String>['1.5', '3', '-2e3', '.5'].map((value) => envValueCode(type: _double, value: value));

      // Assert
      expect(codes, <String>['1.5', '3.0', '-2000.0', '0.5']);
    });

    test('writes a num as an int when it is one, else as a double', () {
      // Act
      final codes = <String>['3', '3.5'].map((value) => envValueCode(type: _num, value: value));

      // Assert
      expect(codes, <String>['3', '3.5']);
    });

    test('writes a bool from true or false', () {
      // Act
      final codes = <String>['true', 'false'].map((value) => envValueCode(type: _bool, value: value));

      // Assert
      expect(codes, <String>['true', 'false']);
    });

    test('writes an enum by the name of its value, with the prefix of the library', () {
      // Act
      final code = envValueCode(type: _mode, value: 'release');

      // Assert
      expect(code, 'config.Mode.release');
    });

    test('writes a list from items separated by commas, without their spaces', () {
      // Act
      final strings = envValueCode(
        type: const EnvTypeSpec(kind: EnvValueKind.string, itemCode: 'String', isList: true),
        value: ' fr , en,de ',
      );
      final ints = envValueCode(
        type: const EnvTypeSpec(kind: EnvValueKind.integer, itemCode: 'int', isList: true),
        value: '1,2',
      );

      // Assert
      expect(strings, "<String>['fr', 'en', 'de']");
      expect(ints, '<int>[1, 2]');
    });

    test('writes an empty value as an empty list', () {
      // Act
      final code = envValueCode(
        type: const EnvTypeSpec(kind: EnvValueKind.boolean, itemCode: 'bool', isList: true),
        value: ' ',
      );

      // Assert
      expect(code, '<bool>[]');
    });

    test('refuses a value that is not of the type', () {
      // Act
      String code({required EnvTypeSpec type, required String value}) => envValueCode(type: type, value: value);

      // Assert
      expect(
        () => code(type: _int, value: '1.5'),
        _refusal("'1.5' is not an int: write a whole number, such as 42, -3 or 0x1F."),
      );
      expect(
        () => code(type: _double, value: 'NaN'),
        _refusal("'NaN' is not a double: write a finite number, such as 1.5 or -2e3."),
      );
      expect(
        () => code(type: _num, value: 'Infinity'),
        _refusal("'Infinity' is not a num: write a finite number, such as 1.5 or -2e3."),
      );
      expect(() => code(type: _bool, value: 'True'), _refusal("'True' is not a bool: write true or false."));
      expect(
        () => code(type: _mode, value: 'profile'),
        _refusal("'profile' is not a value of config.Mode: write one of debug, release."),
      );
    });

    test('refuses an item of a list that is empty or not of the type', () {
      // Arrange
      const ints = EnvTypeSpec(kind: EnvValueKind.integer, itemCode: 'int', isList: true);

      // Act
      void empty() => envValueCode(type: ints, value: '1,,2');
      void wrong() => envValueCode(type: ints, value: '1, two');

      // Assert
      expect(empty, _refusal("item 2 of '1,,2' is empty: remove the extra comma, or write the value of the item."));
      expect(wrong, _refusal("item 2, 'two', is not an int: write a whole number, such as 42, -3 or 0x1F."));
    });
  });

  group('EnvTypeSpec', () {
    test('writes its type as the part declares it', () {
      // Arrange
      const list = EnvTypeSpec(kind: EnvValueKind.integer, itemCode: 'int', isList: true, isNullable: true);

      // Act
      final codes = <String>[_string.code, list.code, _mode.code];

      // Assert
      expect(codes, <String>['String', 'List<int>?', 'config.Mode']);
    });

    test('counts an empty value as missing for every type but String and List', () {
      // Arrange
      const list = EnvTypeSpec(kind: EnvValueKind.integer, itemCode: 'int', isList: true);

      // Act
      final missing = <EnvTypeSpec>[_string, list, _int, _bool, _mode].map((type) => type.isEmptyMissing);

      // Assert
      expect(missing, <bool>[false, false, true, true, true]);
    });
  });
}
