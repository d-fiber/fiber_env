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

/// What a value of a `.env` file is read as.
enum EnvValueKind {
  /// A `String`, as it is written.
  string(description: 'a String'),

  /// An `int`, such as `42`, `-3` or `0x1F`.
  integer(description: 'an int'),

  /// A finite `double`, such as `1.5` or `2e3`.
  decimal(description: 'a double'),

  /// An `int`, or else a finite `double`.
  number(description: 'a num'),

  /// `true` or `false`.
  boolean(description: 'a bool'),

  /// The name of a value of an enum.
  enumValue(description: 'an enum');

  /// The kind in a message, such as `an int`.
  final String description;

  const EnvValueKind({required this.description});
}

/// The type of a field of an `@Env` class, as its part writes it.
final class EnvTypeSpec {
  /// What a value, or an item of a list, is read as.
  final EnvValueKind kind;

  /// Whether the field is a `List` of [kind].
  final bool isList;

  /// Whether the field may be null.
  final bool isNullable;

  /// The type of a value, or of an item of a list, as the library names it,
  /// such as `String` or `config.Mode`.
  final String itemCode;

  /// The names of the values of the enum, when [kind] is
  /// [EnvValueKind.enumValue].
  final List<String> enumValues;

  /// The type of [kind], a list of it when [isList], nullable when
  /// [isNullable].
  const EnvTypeSpec({
    required this.kind,
    required this.itemCode,
    this.isList = false,
    this.isNullable = false,
    this.enumValues = const <String>[],
  });

  /// The type as the part declares it, such as `List<int>?`.
  String get code => '${isList ? 'List<$itemCode>' : itemCode}${isNullable ? '?' : ''}';

  /// Whether an empty value counts as a missing key: true for every type
  /// but a `String`, which keeps it, and a `List`, which is then empty.
  bool get isEmptyMissing => !isList && kind != EnvValueKind.string;
}

/// A field of an `@Env` class.
final class EnvFieldSpec {
  /// The name of the field.
  final String name;

  /// The key it reads.
  final String key;

  /// Its type.
  final EnvTypeSpec type;

  /// The code of the default value of its `@EnvKey`, or null.
  final String? defaultCode;

  /// The field [name] of [type], which reads [key], or [defaultCode].
  const EnvFieldSpec({required this.name, required this.key, required this.type, this.defaultCode});
}

/// A class annotated with `@Env`.
final class EnvClassSpec {
  /// The name of the class.
  final String className;

  /// The file it reads, relative to the root of the package.
  final String path;

  /// Its fields, in their order.
  final List<EnvFieldSpec> fields;

  /// The class [className], whose [fields] read the file [path].
  const EnvClassSpec({required this.className, required this.path, required this.fields});

  /// The name of the class the part declares, `_$<className>`.
  String get partClassName => '_\$$className';
}
