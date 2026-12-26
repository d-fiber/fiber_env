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
import 'dart:io';

import 'package:analyzer/dart/analysis/analysis_context_collection.dart';
import 'package:analyzer/dart/analysis/results.dart';
import 'package:analyzer/diagnostic/diagnostic.dart';
import 'package:build/build.dart';
import 'package:build_test/build_test.dart';
import 'package:fiber_env/src/builder/env_builder.dart';
import 'package:path/path.dart' as p;

/// What a build of the package `app` gave: the parts written under
/// `gen/env/`, by path, and the messages of its errors.
final class EnvBuildResult {
  /// The parts written, by path relative to the root of `app`.
  final Map<String, String> parts;

  /// The messages of the errors of the build.
  final List<String> errors;

  /// Whether the build succeeded.
  final bool isSucceeded;

  const EnvBuildResult({required this.parts, required this.errors, required this.isSucceeded});

  /// The only part written.
  String get part => parts.values.single;
}

/// The import of fiber_env and the part of `lib/src/configuration.dart`,
/// above the classes of a test.
const String envHeader = '''
import 'package:fiber_env/fiber_env.dart';

part '../gen/env/configuration.g.dart';

''';

/// Runs [EnvBuilder] with build_runner on the files of a package `app`, by
/// path relative to its root, such as `lib/src/configuration.dart` and
/// `.env`. Every file is one build_runner sees, but those of [hidden].
Future<EnvBuildResult> runEnvBuild({required Map<String, String> files, List<String> hidden = const <String>[]}) async {
  final readerWriter = TestReaderWriter(rootPackage: 'app');
  await readerWriter.testing.loadIsolateSources();
  final errors = <String>[];
  final result = await testBuilder(
    const EnvBuilder(),
    <String, Object>{for (final MapEntry(:key, :value) in files.entries) 'app|$key': value},
    rootPackage: 'app',
    readerWriter: readerWriter,
    flattenOutput: true,
    isInput: (id) => !hidden.any((path) => id == 'app|$path'),
    onLog: (record) {
      if (record.level.value >= 1000) errors.add(record.message);
    },
  );
  return EnvBuildResult(
    parts: <String, String>{
      for (final id in result.readerWriter.testing.assetsWritten)
        if (id.package == 'app' && id.path.contains('/gen/env/'))
          id.path: result.readerWriter.testing.readString(AssetId(id.package, id.path)),
    },
    errors: errors,
    isSucceeded: result.succeeded,
  );
}

/// The errors and the warnings of the Dart files of a package `app` that
/// depends on fiber_env, which holds [files] by path relative to its root,
/// as the sources of a build and the parts it wrote.
Future<List<String>> envProblemsOf(Map<String, String> files) async {
  final root = Directory.systemTemp.createTempSync('env_analysis').resolveSymbolicLinksSync();
  try {
    final config = File('.dart_tool/package_config.json').absolute;
    final json = jsonDecode(config.readAsStringSync()) as Map<String, Object?>;
    final packages = <Object?>[
      for (final package in json['packages']! as List<Object?>)
        <String, Object?>{
          ...package! as Map<String, Object?>,
          'rootUri': '${config.uri.resolve('${(package as Map<String, Object?>)['rootUri']}')}',
        },
      <String, Object?>{'name': 'app', 'rootUri': '../', 'packageUri': 'lib/'},
    ];
    final written = <String, String>{
      '.dart_tool/package_config.json': jsonEncode(<String, Object?>{'configVersion': 2, 'packages': packages}),
      'pubspec.yaml': 'name: app\n',
      ...files,
    };
    for (final MapEntry(key: path, value: text) in written.entries) {
      File(p.joinAll(<String>[root, ...p.posix.split(path)]))
        ..createSync(recursive: true)
        ..writeAsStringSync(text);
    }
    final session = AnalysisContextCollection(includedPaths: <String>[root]).contextFor(root).currentSession;
    final problems = <String>[];
    for (final path in files.keys.where((path) => path.endsWith('.dart'))) {
      final result = await session.getErrors(p.joinAll(<String>[root, ...p.posix.split(path)]));
      final diagnostics = result is ErrorsResult ? result.diagnostics : const <Diagnostic>[];
      problems.addAll(<String>[
        for (final diagnostic in diagnostics)
          if (diagnostic.severity != Severity.info) '$path: ${diagnostic.message}',
      ]);
    }
    return problems;
  } finally {
    Directory(root).deleteSync(recursive: true);
  }
}
