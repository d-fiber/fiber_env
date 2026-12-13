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

import 'dart:io';

import 'package:build/build.dart';
import 'package:fiber_env/src/builder/env_library_writer.dart';

/// Writes the part of each file of `lib/` and `test/` that holds an `@Env`
/// class under `gen/env/`, in the tree of the file below `src/features/`,
/// or else below `src/` (see [envPartPath]): `lib/src/configuration.dart`
/// gets `lib/gen/env/configuration.g.dart`.
///
/// It reads the `.env` files through build_runner, so a change to one of
/// them runs the build of the files that read it again. A file build_runner
/// does not see stops the build with the line to add to `build.yaml`.
///
/// A file matches several of its build extensions, the first of which
/// gives its part, so it declares a few outputs it never writes. Two files
/// whose parts would have the same path, such as
/// `lib/src/features/config/env.dart` and `lib/src/config/env.dart`, stop
/// the build before it starts: build_runner refuses two inputs that declare
/// one output.
final class EnvBuilder implements Builder {
  /// The builder of the `@Env` classes of a package.
  const EnvBuilder();

  @override
  Map<String, List<String>> get buildExtensions => const <String, List<String>>{
    '^lib/src/features/{{}}.dart': <String>['lib/$envPartsFolder/{{}}.g.dart'],
    '^lib/src/{{}}.dart': <String>['lib/$envPartsFolder/{{}}.g.dart'],
    '^lib/{{}}.dart': <String>['lib/$envPartsFolder/{{}}.g.dart'],
    '^test/src/features/{{}}.dart': <String>['test/$envPartsFolder/{{}}.g.dart'],
    '^test/src/{{}}.dart': <String>['test/$envPartsFolder/{{}}.g.dart'],
    '^test/{{}}.dart': <String>['test/$envPartsFolder/{{}}.g.dart'],
  };

  @override
  Future<void> build(BuildStep buildStep) async {
    final input = buildStep.inputId;
    if (input.path.endsWith('.g.dart')) return;
    final source = await buildStep.readAsString(input);
    if (!source.contains('Env(') || !await buildStep.resolver.isLibrary(input)) return;
    final library = await buildStep.resolver.libraryFor(input);
    final files = <EnvFileSource>[
      for (final path in envPathsOf(library)) await _read(buildStep: buildStep, path: path),
    ];
    final part = envPartOf(library: library, path: input.path, files: files);
    final partPath = envPartPath(input.path);
    if (part == null || partPath == null) return;
    await buildStep.writeAsString(AssetId(input.package, partPath), part);
  }

  /// The file [path] of the package of the input, read by build_runner so
  /// that a change to it runs this step again.
  static Future<EnvFileSource> _read({required BuildStep buildStep, required String path}) async {
    final id = AssetId(buildStep.inputId.package, path);
    if (await buildStep.canRead(id)) {
      return EnvFileSource(path: path, text: await buildStep.readAsString(id));
    }
    return EnvFileSource(
      path: path,
      text: null,
      isOnDisk: File(path).existsSync(),
      isExamplePresent: File('$path.example').existsSync(),
    );
  }
}
