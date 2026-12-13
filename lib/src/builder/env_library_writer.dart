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

import 'package:analyzer/dart/element/element.dart';
import 'package:fiber_env/src/builder/read/env_class_reader.dart';
import 'package:fiber_env/src/builder/read/env_file.dart';
import 'package:fiber_env/src/builder/spec/env_class_spec.dart';
import 'package:fiber_env/src/builder/write/env_part_writer.dart';
import 'package:fiber_env/src/builder/write/env_value_code.dart';
import 'package:path/path.dart' as p;
import 'package:source_gen/source_gen.dart';

/// The folder, under `lib/` and under `test/`, that holds the parts the
/// builder writes, in the same tree as the files they belong to.
const String envPartsFolder = 'gen/env';

/// What the build reads of a `.env` file.
final class EnvFileSource {
  /// The path of the file, relative to the root of the package.
  final String path;

  /// Its content, or null when build_runner cannot read it.
  final String? text;

  /// Whether the file exists on the disk, so that a file build_runner
  /// cannot read is one it does not see rather than a missing one.
  final bool isOnDisk;

  /// Whether `<path>.example` exists on the disk, which the message of a
  /// missing file suggests to copy.
  final bool isExamplePresent;

  /// The file [path], of content [text].
  const EnvFileSource({required this.path, required this.text, this.isOnDisk = false, this.isExamplePresent = false});
}

/// The path of the part of the file [path], both relative to the root of
/// the package, in the tree of the file below `src/features/`, or else
/// below `src/`: `lib/src/features/settings/configuration.dart` gives
/// `lib/gen/env/settings/configuration.g.dart`, `lib/src/configuration.dart`
/// gives `lib/gen/env/configuration.g.dart`, and `lib/configuration.dart`
/// gives `lib/gen/env/configuration.g.dart`. Null when [path] is neither in
/// `lib/` nor in `test/`.
String? envPartPath(String path) {
  final parts = p.posix.split(path);
  if (parts.length < 2 || !(parts.first == 'lib' || parts.first == 'test')) {
    return null;
  }
  final folders = parts.sublist(1, parts.length - 1);
  final isSrc = folders.isNotEmpty && folders.first == 'src';
  final isFeatures = isSrc && folders.length > 1 && folders[1] == 'features';
  return p.posix.joinAll(<String>[
    parts.first,
    ...p.posix.split(envPartsFolder),
    ...folders.skip(isFeatures ? 2 : (isSrc ? 1 : 0)),
    '${p.posix.basenameWithoutExtension(parts.last)}.g.dart',
  ]);
}

/// The paths of the `.env` files the `@Env` classes of [library] read,
/// relative to the root of the package, each once.
List<String> envPathsOf(LibraryElement library) {
  final paths = <String>[];
  for (final element in library.classes) {
    final annotation = envAnnotationOf(element: element, name: 'Env');
    if (annotation == null) continue;
    final path = envPathOf(element: element, annotation: annotation);
    if (!paths.contains(path)) paths.add(path);
  }
  return paths;
}

/// The part of [library], the file [path] relative to the root of its
/// package, written at [envPartPath], or null when it holds no `@Env`
/// class. [files] are the `.env` files of [envPathsOf].
///
/// It throws an [InvalidGenerationSourceError] when a class cannot be
/// written, when a file cannot be read, when a key is missing or a value
/// does not read as its field, or when the library does not declare the
/// part where the builder writes it.
String? envPartOf({required LibraryElement library, required String path, required List<EnvFileSource> files}) {
  final fileName = p.posix.basename(path);
  final partPath = envPartPath(path);
  if (partPath == null) return null;
  final partUri = p.posix.relative(partPath, from: p.posix.dirname(path));
  final partOf = p.posix.relative(path, from: p.posix.dirname(partPath));
  final classes = <EnvPartClass>[];
  final parsed = <String, EnvFile>{};
  for (final element in library.classes) {
    final annotation = envAnnotationOf(element: element, name: 'Env');
    if (annotation == null) continue;
    _checkPart(library: library, element: element, fileName: fileName, partUri: partUri);
    final spec = readEnvClass(element: element, annotation: annotation, library: library);
    final file = parsed[spec.path] ??= _parse(
      element: element,
      source: _sourceOf(files: files, spec: spec),
    );
    classes.add(
      EnvPartClass(
        spec: spec,
        constants: <EnvConstant>[
          for (final field in spec.fields) _constant(element: element, spec: spec, field: field, file: file),
        ],
      ),
    );
  }
  return classes.isEmpty ? null : writeEnvPart(fileName: fileName, partOf: partOf, classes: classes);
}

EnvFileSource _sourceOf({required List<EnvFileSource> files, required EnvClassSpec spec}) =>
    files.where((file) => file.path == spec.path).firstOrNull ?? EnvFileSource(path: spec.path, text: null);

EnvFile _parse({required ClassElement element, required EnvFileSource source}) {
  final text = source.text;
  final path = source.path;
  if (text == null) {
    throw InvalidGenerationSourceError(
      source.isOnDisk
          ? 'build_runner does not see $path, the file of @Env ${element.name}, so the build would not run again '
                'when it changes: declare it in the build.yaml of the package, next to its pubspec.yaml:\n\n'
                'additional_public_assets:\n  - $path\n'
          : '$path, the file of @Env ${element.name}, does not exist: create it in the package, next to its '
                'pubspec.yaml, ${source.isExamplePresent ? 'by copying $path.example' : 'with a line KEY=value for each '
                          '@EnvKey of ${element.name}'}.',
      element: element,
    );
  }
  try {
    return EnvFile.parse(text);
  } on EnvFileException catch (error) {
    throw InvalidGenerationSourceError('$path, line ${error.line}: ${error.message}', element: element);
  }
}

EnvConstant _constant({
  required ClassElement element,
  required EnvClassSpec spec,
  required EnvFieldSpec field,
  required EnvFile file,
}) {
  final where = '${spec.className}.${field.name}';
  final entry = file[field.key];
  final isMissing = entry == null || (field.type.isEmptyMissing && entry.value.trim().isEmpty);
  if (!isMissing) {
    try {
      return EnvConstant(
        field: field,
        code: envValueCode(type: field.type, value: entry.value),
      );
    } on EnvValueException catch (error) {
      throw InvalidGenerationSourceError(
        '${spec.path}, line ${entry.line}: ${field.key} of $where is ${field.type.code}, and $error',
        element: _fieldOf(element: element, name: field.name),
      );
    }
  }
  final defaultCode = field.defaultCode;
  if (defaultCode != null) return EnvConstant(field: field, code: defaultCode);
  if (field.type.isNullable) return EnvConstant(field: field, code: 'null');
  throw InvalidGenerationSourceError(
    '${field.key} ${entry == null ? 'is missing from' : 'is empty in'} ${spec.path}, and $where needs it: add '
    '${field.key}=<value> to ${spec.path}, give its @EnvKey a defaultValue, or declare it nullable.',
    element: _fieldOf(element: element, name: field.name),
  );
}

Element _fieldOf({required ClassElement element, required String name}) =>
    element.fields.where((field) => field.name == name).firstOrNull ?? element;

/// Refuses [library], the file [fileName] that holds the `@Env` class
/// [element], when it does not declare its part at [partUri], with the
/// line to write.
void _checkPart({
  required LibraryElement library,
  required ClassElement element,
  required String fileName,
  required String partUri,
}) {
  final expected = library.uri.resolve(partUri);
  final declared = <String>[
    for (final part in library.firstFragment.partIncludes)
      if (part.uri case DirectiveUriWithRelativeUriString(:final relativeUriString)) relativeUriString,
  ];
  if (declared.any((uri) => library.uri.resolve(uri) == expected)) return;
  final misplaced = declared.where((uri) => uri.contains('$envPartsFolder/')).firstOrNull;
  if (misplaced != null) {
    throw InvalidGenerationSourceError(
      "$fileName declares part '$misplaced', where the builder does not write the values of its @Env classes: "
      "replace it with part '$partUri';.",
      element: element,
    );
  }
  throw InvalidGenerationSourceError(
    "$fileName holds the @Env class ${element.name}: add part '$partUri'; below its imports.",
    element: element,
  );
}
