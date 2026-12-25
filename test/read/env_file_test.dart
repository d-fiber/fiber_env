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

import 'package:fiber_env/src/builder/read/env_file.dart';
import 'package:test/test.dart';

Map<String, String> _values(String text) => <String, String>{
  for (final entry in EnvFile.parse(text).entries.values) entry.key: entry.value,
};

Matcher _refusal({required int line, required String message}) => throwsA(
  isA<EnvFileException>()
      .having((error) => error.line, 'line', line)
      .having((error) => error.message, 'message', contains(message)),
);

void main() {
  group('EnvFile.parse', () {
    test('reads KEY=value lines, without the spaces around the = and the value', () {
      // Act
      final values = _values('A=1\nB = two words \n  C=  3');

      // Assert
      expect(values, <String, String>{'A': '1', 'B': 'two words', 'C': '3'});
    });

    test('skips the blank lines and the comments', () {
      // Act
      final values = _values('\n# A comment\n   # Another\n\nA=1\n');

      // Assert
      expect(values, <String, String>{'A': '1'});
    });

    test('ends a value without quotes at a # that follows a space', () {
      // Act
      final values = _values('A=1 # the first\nCOLOR=#fff\nURL=https://example.com/#top\nB=x\t# tab');

      // Assert
      expect(values, <String, String>{'A': '1', 'COLOR': '#fff', 'URL': 'https://example.com/#top', 'B': 'x'});
    });

    test('ignores export before the key', () {
      // Act
      final values = _values('export A=1\nexport\tB=2\nexporter=3');

      // Assert
      expect(values, <String, String>{'A': '1', 'B': '2', 'exporter': '3'});
    });

    test('keeps a value in single quotes as it is written', () {
      // Act
      final values = _values(
        r"A=' spaced # not a comment \n '  # a comment"
        '\nB=\'"\'',
      );

      // Assert
      expect(values, <String, String>{'A': r' spaced # not a comment \n ', 'B': '"'});
    });

    test('reads the escapes of a value in double quotes', () {
      // Act
      final values = _values(r'A="line\nnext\ttab\r\"quoted\" \\ $HOME" # comment');

      // Assert
      expect(values, <String, String>{'A': 'line\nnext\ttab\r"quoted" \\ \$HOME'});
    });

    test('reads an empty value, with or without quotes', () {
      // Act
      final values = _values('A=\nB=""\nC=\'\'\nD= # nothing');

      // Assert
      expect(values, <String, String>{'A': '', 'B': '', 'C': '', 'D': ''});
    });

    test('reads the lines of Windows and a byte order mark', () {
      // Act
      final values = _values('\uFEFFA=1\r\nB="2"\r\n');

      // Assert
      expect(values, <String, String>{'A': '1', 'B': '2'});
    });

    test('keeps the line of each entry', () {
      // Act
      final file = EnvFile.parse('# Header\n\nA=1\nB=2');

      // Assert
      expect(file['A']?.line, 3);
      expect(file['B']?.line, 4);
      expect(file['C'], isNull);
    });

    test('keeps a = and a quote inside a value', () {
      // Act
      final values = _values("QUERY=a=b&c=d\nNAME=O'Brien");

      // Assert
      expect(values, <String, String>{'QUERY': 'a=b&c=d', 'NAME': "O'Brien"});
    });

    test('refuses a line without =', () {
      // Act
      void parse() => EnvFile.parse('A=1\nB');

      // Assert
      expect(parse, _refusal(line: 2, message: 'the line is not KEY=value'));
    });

    test('refuses a key that is not made of letters, digits and _', () {
      // Act
      void parse() => EnvFile.parse('API-URL=1');

      // Assert
      expect(parse, _refusal(line: 1, message: 'the text before = is not a key'));
    });

    test('refuses a key that starts with a digit', () {
      // Act
      void parse() => EnvFile.parse('1A=1');

      // Assert
      expect(parse, _refusal(line: 1, message: 'the text before = is not a key'));
    });

    test('refuses a key set twice', () {
      // Act
      void parse() => EnvFile.parse('A=1\n\nA=2');

      // Assert
      expect(parse, _refusal(line: 3, message: 'A is already set on line 1'));
    });

    test('refuses a quote that does not close on its line', () {
      // Act
      void single() => EnvFile.parse("A='open");
      void double() => EnvFile.parse('A="open\nB=1"');

      // Assert
      expect(single, _refusal(line: 1, message: "the value of A opens a ' that does not close on its line"));
      expect(double, _refusal(line: 1, message: 'the value of A opens a " that does not close on its line'));
    });

    test('refuses text after the closing quote', () {
      // Act
      void parse() => EnvFile.parse('A="a"b');

      // Assert
      expect(parse, _refusal(line: 1, message: 'the value of A goes on after its closing quote'));
    });

    test('refuses an unknown escape in double quotes', () {
      // Act
      void parse() => EnvFile.parse(r'A="C:\Users"');

      // Assert
      expect(parse, _refusal(line: 1, message: r'\U in the value of A is not an escape'));
    });

    test('a file of old Mac line ends, with a lone carriage return, sets each key', () {
      // Arrange
      const text = 'A=1\rB=2\r';

      // Act
      final file = EnvFile.parse(text);

      // Assert
      expect(<String?>[file['A']?.value, file['B']?.value], <String?>['1', '2']);
    });

    test('a file of mixed line ends numbers its lines as an editor does', () {
      // Arrange
      const text = 'A=1\r\nB=2\rC=3\nA=4\n';

      // Act
      Object? parse() => EnvFile.parse(text);

      // Assert
      expect(parse, throwsA(isA<EnvFileException>().having((error) => error.line, 'line', 4)));
    });
  });

  group('EnvFile.isKey', () {
    test('takes letters, digits and _, not starting with a digit', () {
      // Act
      final keys = <String>['API_URL', '_A', 'a1', '1A', 'A-B', 'A.B', ''].where(EnvFile.isKey);

      // Assert
      expect(keys, <String>['API_URL', '_A', 'a1']);
    });
  });
}
