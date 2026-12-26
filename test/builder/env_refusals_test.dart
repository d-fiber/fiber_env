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

/// Each test runs build_runner and resolves fiber_env, which takes long on
/// a busy machine.
@Timeout(Duration(minutes: 2))
library;

import 'package:test/test.dart';

import '../support/env_build.dart';

/// A class that a test refuses, the `.env` it reads, and a part of the
/// message the build stops with.
final class _Refusal {
  final String description;
  final String classes;
  final String env;
  final String header;
  final String message;

  const _Refusal({
    required this.description,
    required this.classes,
    required this.message,
    this.env = 'A=1\n',
    this.header = envHeader,
  });
}

const List<_Refusal> _refusals = <_Refusal>[
  _Refusal(
    description: 'a class that is not abstract final',
    classes: r'''
@Env('.env')
final class Configuration {
  @EnvKey(name: 'A')
  static const String a = _$Configuration.a;
}
''',
    message: 'Configuration is not abstract final: declare abstract final class Configuration',
  ),
  _Refusal(
    description: 'a field that is not static const',
    classes: r'''
@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'A')
  static final String a = _$Configuration.a;
}
''',
    message: r'Configuration.a is not static const: declare it static const String a = _$Configuration.a;',
  ),
  _Refusal(
    description: 'a field without an initializer',
    classes: '''
@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'A')
  static const String a;
}
''',
    message:
        'Configuration.a does not read its value from the part of Configuration: declare it static const String '
        r'a = _$Configuration.a;',
  ),
  _Refusal(
    description: 'a field that reads another constant of the part',
    classes: r'''
@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'A')
  static const String a = _$Configuration.b;

  @EnvKey(name: 'B')
  static const String b = _$Configuration.b;
}
''',
    env: 'A=1\nB=2\n',
    message: 'Configuration.a does not read its value from the part of Configuration',
  ),
  _Refusal(
    description: 'a field that reads the part without @EnvKey',
    classes: r'''
@Env('.env')
abstract final class Configuration {
  static const String a = _$Configuration.a;
}
''',
    message: "Configuration.a reads the part of Configuration without a key: annotate it with @EnvKey(name: 'KEY')",
  ),
  _Refusal(
    description: 'a type that a value cannot give',
    classes: r'''
@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'A')
  static const Uri a = _$Configuration.a;
}
''',
    message: 'Configuration.a is a Uri, which a .env value cannot give',
  ),
  _Refusal(
    description: 'a list of nullable items',
    classes: r'''
@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'A')
  static const List<String?> a = _$Configuration.a;
}
''',
    message: 'Configuration.a is a List<String?>, which a .env value cannot give',
  ),
  _Refusal(
    description: 'a key that is not one of a .env file',
    classes: r'''
@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'API-URL')
  static const String a = _$Configuration.a;
}
''',
    message: "The @EnvKey of Configuration.a names 'API-URL', which is not a key of a .env file",
  ),
  _Refusal(
    description: 'two fields that read one key',
    classes: r'''
@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'A')
  static const String a = _$Configuration.a;

  @EnvKey(name: 'A')
  static const int b = _$Configuration.b;
}
''',
    message: 'Configuration.b and Configuration.a both read A: give each field its own key.',
  ),
  _Refusal(
    description: 'a default of another type',
    classes: r'''
@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'B', defaultValue: 'three')
  static const int b = _$Configuration.b;
}
''',
    message: 'The defaultValue of Configuration.b is String, not int: give a default of the type of the field.',
  ),
  _Refusal(
    description: 'a path outside the package',
    classes: r'''
@Env('../.env')
abstract final class Configuration {
  @EnvKey(name: 'A')
  static const String a = _$Configuration.a;
}
''',
    message: "The @Env of Configuration reads '../.env': give the path of a file inside the package",
  ),
  _Refusal(
    description: 'a missing key',
    classes: r'''
@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'API_URL')
  static const String apiUrl = _$Configuration.apiUrl;
}
''',
    message:
        'API_URL is missing from .env, and Configuration.apiUrl needs it: add API_URL=<value> to .env, give its '
        '@EnvKey a defaultValue, or declare it nullable.',
  ),
  _Refusal(
    description: 'an empty value for an int',
    classes: r'''
@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'A')
  static const int a = _$Configuration.a;
}
''',
    env: 'A=\n',
    message: 'A is empty in .env, and Configuration.a needs it',
  ),
  _Refusal(
    description: 'a value that is not an int',
    classes: r'''
@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'PORT')
  static const int port = _$Configuration.port;
}
''',
    env: '# The port.\nPORT=80a\n',
    message: '.env, line 2: PORT of Configuration.port is int, and the value is not an int: write a whole number',
  ),
  _Refusal(
    description: 'a value that is not a bool',
    classes: r'''
@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'A')
  static const bool a = _$Configuration.a;
}
''',
    env: 'A=yes\n',
    message: 'the value is not a bool: write true or false.',
  ),
  _Refusal(
    description: 'a value that is not one of the enum',
    classes: r'''
enum Mode { debug, release }

@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'A')
  static const Mode a = _$Configuration.a;
}
''',
    env: 'A=profile\n',
    message: 'the value is not a value of Mode: write one of debug, release.',
  ),
  _Refusal(
    description: 'an item of a list that is not a double',
    classes: r'''
@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'A')
  static const List<double> a = _$Configuration.a;
}
''',
    env: 'A=1.5, x\n',
    message: 'item 2 is not a double',
  ),
  _Refusal(
    description: 'an empty item of a list',
    classes: r'''
@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'A')
  static const List<String> a = _$Configuration.a;
}
''',
    env: 'A=a,b,\n',
    message: 'item 3 is empty',
  ),
  _Refusal(
    description: 'a line of the file that is not KEY=value',
    classes: r'''
@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'A')
  static const String a = _$Configuration.a;
}
''',
    env: 'A=1\nB\n',
    message: '.env, line 2: the line is not KEY=value',
  ),
  _Refusal(
    description: 'a key set twice in the file',
    classes: r'''
@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'A')
  static const String a = _$Configuration.a;
}
''',
    env: 'A=1\nA=2\n',
    message: '.env, line 2: A is already set on line 1: keep one of the two lines.',
  ),
  _Refusal(
    description: 'a file without its part',
    classes: r'''
@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'A')
  static const String a = _$Configuration.a;
}
''',
    header: "import 'package:fiber_env/fiber_env.dart';\n\n",
    message:
        "configuration.dart holds the @Env class Configuration: add part '../gen/env/configuration.g.dart'; "
        'below its imports.',
  ),
  _Refusal(
    description: 'a file with its part at another path',
    classes: r'''
@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'A')
  static const String a = _$Configuration.a;
}
''',
    header: "import 'package:fiber_env/fiber_env.dart';\n\npart '../gen/env/src/configuration.g.dart';\n\n",
    message:
        "configuration.dart declares part '../gen/env/src/configuration.g.dart', where the builder does not "
        "write the values of its @Env classes: replace it with part '../gen/env/configuration.g.dart';.",
  ),
];

void main() {
  for (final refusal in _refusals) {
    test('refuses ${refusal.description}', () async {
      // Arrange
      final files = <String, String>{
        'lib/src/configuration.dart': '${refusal.header}${refusal.classes}',
        '.env': refusal.env,
      };

      // Act
      final result = await runEnvBuild(files: files);

      // Assert
      expect(result.isSucceeded, isFalse);
      expect(result.parts, isEmpty);
      expect(result.errors.join('\n'), contains(refusal.message));
    });
  }
}
