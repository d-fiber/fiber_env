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

@TestOn('vm')
library;

import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

/// The words of the watch family, which `stream()` and "follow" replace.
const List<String> _retiredStreamWords = <String>['watch', 'watched', 'watcher', 'watching', 'watches', 'watchable'];

/// The names of `dart:core` that end with a scope word and that the
/// generated code may call.
const List<String> _coreNames = <String>[
  'hashAll',
  'hashAllUnordered',
  'addAll',
  'containsAll',
  'replaceAll',
  'forEach',
];

/// The parts of the example, which CI keeps equal to what the builder
/// writes.
List<File> _generatedFiles() =>
    Directory(p.join('example', 'lib'))
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('.g.dart'))
        .toList();

/// The lower-case words of [identifier], split at each capital letter and
/// each underscore.
List<String> _wordsOf(String identifier) => identifier
    .replaceAllMapped(RegExp('([a-z0-9])([A-Z])'), (match) => '${match[1]}_${match[2]}')
    .split(RegExp(r'[_$]'))
    .where((word) => word.isNotEmpty)
    .map((word) => word.toLowerCase())
    .toList();

/// Whether [identifier] breaks the naming rules: a word of the watch
/// family, an `open` of setup, or a member named after its scope.
bool _isBanned(String identifier) {
  final words = _wordsOf(identifier);
  final isRetiredStreamWord = words.any(_retiredStreamWords.contains);
  final isOpen = words.firstOrNull == 'open' || identifier == 'isOpen' || identifier == 'isOpened';
  final isScoped = RegExp(r'^_?[a-z]+(All|Each|Many)$').hasMatch(identifier) && !_coreNames.contains(identifier);
  return isRetiredStreamWord || isOpen || isScoped;
}

/// The names of [code] that break the naming rules, each once, in their
/// order.
List<String> _bannedNamesOf(String code) {
  final banned = <String>[];
  for (final match in RegExp(r'[A-Za-z_$][A-Za-z0-9_$]*').allMatches(code)) {
    final identifier = match[0]!;
    if (!banned.contains(identifier) && _isBanned(identifier)) banned.add(identifier);
  }
  return banned;
}

void main() {
  test('the check finds each kind of banned name, and passes the names of dart:core', () {
    // Arrange
    const code = r'''
Stream<List<Note>> watchNotes() => notes.watched;
static Future<Notes> open() async => Notes.openInMemory(isOpen: true);
void deleteAll() => upsertEach(insertMany);
int get hashCode => Object.hashAll([stopwatch, opener, _$noteWatcher]);
''';

    // Act
    final banned = _bannedNamesOf(code);

    // Assert
    expect(banned, <String>[
      'watchNotes',
      'watched',
      'open',
      'openInMemory',
      'isOpen',
      'deleteAll',
      'upsertEach',
      'insertMany',
      r'_$noteWatcher',
    ]);
  });

  test('the parts hold no watch word, no open of setup and no scoped member', () {
    // Arrange
    final files = _generatedFiles();

    // Act
    final banned = <String, List<String>>{for (final file in files) file.path: _bannedNamesOf(file.readAsStringSync())}
      ..removeWhere((_, names) => names.isEmpty);

    // Assert
    expect(files.map((file) => p.basename(file.path)), contains('configuration.g.dart'));
    expect(banned, isEmpty);
  });

  test('the parts ignore the lints, and nothing else', () {
    // Arrange
    final files = _generatedFiles();

    // Act
    final ignores = <String, List<String>>{
      for (final file in files)
        file.path: RegExp(
          r'^// ignore.*$',
          multiLine: true,
        ).allMatches(file.readAsStringSync()).map((match) => match[0]!).toList(),
    };

    // Assert
    expect(ignores.values, everyElement(<String>['// ignore_for_file: type=lint']));
  });
}
