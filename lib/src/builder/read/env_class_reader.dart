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

import 'package:analyzer/dart/constant/value.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/dart/element/nullability_suffix.dart';
import 'package:analyzer/dart/element/type.dart';
import 'package:fiber_env/src/builder/read/env_file.dart';
import 'package:fiber_env/src/builder/spec/env_class_spec.dart';
import 'package:fiber_env/src/builder/write/env_value_code.dart';
import 'package:path/path.dart' as p;
import 'package:source_gen/source_gen.dart';

/// The annotation [name] of fiber_env on [element], or null.
DartObject? envAnnotationOf({required Element element, required String name}) {
  for (final annotation in element.metadata.annotations) {
    final value = annotation.computeConstantValue();
    final type = value?.type?.element;
    if (type != null && type.name == name && '${type.library?.uri}'.startsWith('package:fiber_env/')) {
      return value;
    }
  }
  return null;
}

/// The path of the file the `@Env` class [element] reads, normalized, as
/// its [annotation] gives it, or a refusal when it is not a path inside the
/// package.
String envPathOf({required ClassElement element, required DartObject annotation}) {
  final path = annotation.getField('path')?.toStringValue() ?? '';
  final normalized = p.posix.normalize(path.replaceAll(r'\', '/'));
  if (path.trim().isEmpty ||
      p.posix.isAbsolute(normalized) ||
      normalized == '.' ||
      normalized == '..' ||
      normalized.startsWith('../')) {
    throw InvalidGenerationSourceError(
      "The @Env of ${element.name} reads '$path': give the path of a file inside the package, from the folder of "
      "its pubspec.yaml, such as path: '.env'.",
      element: element,
    );
  }
  return normalized;
}

/// The `@Env` class [element], annotated with [annotation], and the code of
/// the default value of each field that has one.
///
/// It throws an [InvalidGenerationSourceError] when the class is not
/// `abstract final`, or when a field is not `static const`, names no key,
/// does not read its constant of the part, or has a type that a `.env`
/// value cannot give.
EnvClassSpec readEnvClass({
  required ClassElement element,
  required DartObject annotation,
  required LibraryElement library,
}) {
  final className = element.name!;
  if (!element.isAbstract || !element.isFinal) {
    throw InvalidGenerationSourceError(
      '$className is not abstract final: declare abstract final class $className, a class that holds constants '
      'and is never created.',
      element: element,
    );
  }
  final path = envPathOf(element: element, annotation: annotation);
  final fields = <EnvFieldSpec>[];
  for (final field in element.fields) {
    if (!field.isOriginDeclaration) continue;
    final key = envAnnotationOf(element: field, name: 'EnvKey');
    if (key == null) {
      _refuseUnnamed(className: className, field: field);
      continue;
    }
    final spec = _field(className: className, field: field, annotation: key, library: library);
    final same = fields.where((other) => other.key == spec.key).firstOrNull;
    if (same != null) {
      throw InvalidGenerationSourceError(
        '$className.${spec.name} and $className.${same.name} both read ${spec.key}: give each field its own key.',
        element: field,
      );
    }
    fields.add(spec);
  }
  return EnvClassSpec(className: className, path: path, fields: fields);
}

/// Refuses [field] when it reads the part without a key.
void _refuseUnnamed({required String className, required FieldElement field}) {
  final initializer = field.constantInitializer?.toSource() ?? '';
  if (!initializer.startsWith('_\$$className.')) return;
  throw InvalidGenerationSourceError(
    "$className.${field.name} reads the part of $className without a key: annotate it with @EnvKey('KEY'), the "
    'key of the .env file it reads.',
    element: field,
  );
}

EnvFieldSpec _field({
  required String className,
  required FieldElement field,
  required DartObject annotation,
  required LibraryElement library,
}) {
  final name = field.name!;
  final key = annotation.getField('name')?.toStringValue() ?? '';
  final type = _typeOf(className: className, field: field, library: library);
  final expected = '_\$$className.$name';
  final declaration = 'static const ${type.code} $name = $expected;';
  if (!field.isStatic || !field.isConst) {
    throw InvalidGenerationSourceError('$className.$name is not static const: declare it $declaration', element: field);
  }
  final initializer = field.constantInitializer?.toSource().replaceAll(RegExp(r'\s'), '');
  if (initializer != expected) {
    throw InvalidGenerationSourceError(
      '$className.$name does not read its value from the part of $className: declare it $declaration',
      element: field,
    );
  }
  if (!EnvFile.isKey(key)) {
    throw InvalidGenerationSourceError(
      "The @EnvKey of $className.$name names '$key', which is not a key of a .env file: write it with letters, "
      'digits and _, not starting with a digit, such as API_URL.',
      element: field,
    );
  }
  final defaultValue = annotation.getField('defaultValue');
  return EnvFieldSpec(
    name: name,
    key: key,
    type: type,
    defaultCode: defaultValue == null || defaultValue.isNull
        ? null
        : _defaultCode(className: className, field: field, type: type, value: defaultValue, library: library),
  );
}

EnvTypeSpec _typeOf({required String className, required FieldElement field, required LibraryElement library}) {
  final type = field.type;
  final isNullable = type.nullabilitySuffix == NullabilitySuffix.question;
  final refusal = InvalidGenerationSourceError(
    '$className.${field.name} is ${field.hasImplicitType ? 'declared without a type' : 'a ${type.getDisplayString()}'}'
    ', which a .env value cannot give: declare it a String, an int, a double, a num, a bool, an enum, a List of one '
    'of them, or one of them nullable.',
    element: field,
  );
  if (field.hasImplicitType || type is! InterfaceType) throw refusal;
  final isList = type.isDartCoreList;
  final item = isList ? type.typeArguments.single : type;
  if (item is! InterfaceType || (isList && item.nullabilitySuffix == NullabilitySuffix.question)) throw refusal;
  final kind = _kindOf(item);
  if (kind == null) throw refusal;
  final itemElement = item.element;
  return EnvTypeSpec(
    kind: kind,
    isList: isList,
    isNullable: isNullable,
    itemCode: _nameOf(className: className, field: field, element: itemElement, library: library),
    enumValues: <String>[
      if (itemElement is EnumElement)
        for (final constant in itemElement.constants) constant.name!,
    ],
  );
}

EnvValueKind? _kindOf(InterfaceType type) {
  if (type.isDartCoreString) return EnvValueKind.string;
  if (type.isDartCoreInt) return EnvValueKind.integer;
  if (type.isDartCoreDouble) return EnvValueKind.decimal;
  if (type.isDartCoreNum) return EnvValueKind.number;
  if (type.isDartCoreBool) return EnvValueKind.boolean;
  if (type.element is EnumElement) return EnvValueKind.enumValue;
  return null;
}

/// How [library] names [element]: `Mode`, or `config.Mode` when it imports
/// it with a prefix, or a refusal when it does not see it.
String _nameOf({
  required String className,
  required FieldElement field,
  required InterfaceElement element,
  required LibraryElement library,
}) {
  final name = element.name!;
  final fragment = library.firstFragment;
  if (_same(found: fragment.scope.lookup(name).getter, element: element)) return name;
  for (final prefix in fragment.prefixes) {
    if (_same(found: prefix.scope.lookup(name).getter, element: element)) return '${prefix.name}.$name';
  }
  throw InvalidGenerationSourceError(
    '$className.${field.name} is a $name, which its file does not import itself: import ${element.library.uri}, '
    'so that its part can name it.',
    element: field,
  );
}

bool _same({required Element? found, required Element element}) =>
    found != null && found.baseElement == element.baseElement;

String _defaultCode({
  required String className,
  required FieldElement field,
  required EnvTypeSpec type,
  required DartObject value,
  required LibraryElement library,
}) {
  final valueType = value.type;
  final fieldType = library.typeSystem.promoteToNonNull(field.type);
  if (valueType == null || !library.typeSystem.isAssignableTo(valueType, fieldType)) {
    throw InvalidGenerationSourceError(
      'The defaultValue of $className.${field.name} is ${valueType?.getDisplayString() ?? 'unknown'}, not '
      '${fieldType.getDisplayString()}: give a default of the type of the field'
      '${type.isList ? ', such as <${type.itemCode}>[...]' : ''}.',
      element: field,
    );
  }
  if (!type.isList) return _itemCode(className: className, field: field, type: type, value: value);
  final items = value.toListValue()!;
  return '<${type.itemCode}>[${items.map((item) => _itemCode(className: className, field: field, type: type, value: item)).join(', ')}]';
}

String _itemCode({
  required String className,
  required FieldElement field,
  required EnvTypeSpec type,
  required DartObject value,
}) {
  final code = switch (value.type) {
    final DartType type when type.isDartCoreString => envStringCode(value.toStringValue()!),
    final DartType type when type.isDartCoreInt => '${value.toIntValue()}',
    final DartType type when type.isDartCoreDouble => envDoubleCode(value.toDoubleValue()!),
    final DartType type when type.isDartCoreBool => '${value.toBoolValue()}',
    _ => '${type.itemCode}.${value.variable?.name ?? value.getField('_name')?.toStringValue()}',
  };
  if (code != null) return code;
  throw InvalidGenerationSourceError(
    'The defaultValue of $className.${field.name} is not a finite number: give a number such as 1.5.',
    element: field,
  );
}
