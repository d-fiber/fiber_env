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

import 'package:meta/meta_meta.dart';

/// A class whose fields are read from a `.env` file at build time: the
/// builder writes each value as a constant of the part of its file, under
/// `lib/gen/env/`, so the app reads `Configuration.apiUrl` as any other
/// constant, in a `const` context too.
///
/// The class is `abstract final`, and each field is `static const`, names
/// its key with [EnvKey], and reads the constant of the same name that the
/// builder writes in `_$<Class>`:
///
/// ```dart
/// part '../gen/env/configuration.g.dart';
///
/// @Env('.env')
/// abstract final class Configuration {
///   @EnvKey(name: 'API_URL')
///   static const String apiUrl = _$Configuration.apiUrl;
///
///   @EnvKey(name: 'RETRIES', defaultValue: 3)
///   static const int retries = _$Configuration.retries;
/// }
/// ```
///
/// The values end up in the compiled app in clear: a `.env` file holds
/// configuration, not secrets that the users of the app must not read.
@Target(<TargetKind>{TargetKind.classType})
final class Env {
  /// The file the values are read from, relative to the root of the
  /// package, the folder of its `pubspec.yaml`, such as `.env` or
  /// `config/.env.prod`.
  ///
  /// build_runner only reads the files it sees: one outside `lib/`,
  /// `test/`, `assets/` and the other folders it reads by default is
  /// declared in the `additional_public_assets` of the `build.yaml` of the
  /// package, so that the build sees it and runs again when it changes.
  final String path;

  /// The class read from the file at [path].
  const Env(this.path);
}

/// The key of the `.env` file a field of an [Env] class reads, such as
/// `API_URL` for the line `API_URL=https://api.example.com`.
///
/// The type of the field says how the value is read: a `String` as it is,
/// an `int`, a `double`, a `num` or a `bool` (`true` or `false`) parsed, an
/// enum by the name of one of its values, and a `List` of one of them from
/// values separated by commas. A value that does not parse stops the build.
///
/// A key that is missing, or empty for a field that is neither a `String`
/// nor a `List`, gives [defaultValue] when there is one, `null` for a
/// nullable field, and stops the build otherwise.
@Target(<TargetKind>{TargetKind.field})
final class EnvKey {
  /// The key in the file, such as `API_URL`.
  final String name;

  /// The value when the key is missing, of the type of the field, such as
  /// `3` for an `int` or `<String>['fr', 'en']` for a `List<String>`.
  final Object? defaultValue;

  /// The field reads the key [name], or [defaultValue] when it is missing.
  const EnvKey({required this.name, this.defaultValue});
}
