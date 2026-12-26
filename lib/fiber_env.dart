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

/// Typed constants read from a `.env` file at build time.
///
/// Annotate an `abstract final` class with `@Env`, each of its fields with
/// `@EnvKey`, declare its part, and the builder writes the values of the
/// file as constants of Dart, checked against the types of the fields:
///
/// ```dart
/// // lib/src/configuration.dart
/// part '../gen/env/configuration.g.dart';
///
/// @Env('.env')
/// abstract final class Configuration {
///   @EnvKey(name: 'API_URL')
///   static const String apiUrl = _$Configuration.apiUrl;
///
///   @EnvKey(name: 'LANGUAGES')
///   static const List<String> languages = _$Configuration.languages;
/// }
/// ```
///
/// A missing key, or a value that does not read as its field, stops the
/// build with the key, the file and the field at fault.
library;

export 'package:fiber_env/src/annotation/env.dart';
