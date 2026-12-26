## 3.0.1

### Fixes

* The generated parts ignore only the lints, with `// ignore_for_file: type=lint`, and no longer `unused_element`. An `@Env` class without an `@EnvKey` field gets no class `_$<Class>` in the part, as nothing would use it, so a package that analyzes its generated parts sees no warning.

## 3.0.0

### Breaking changes

* `Env` takes its path by position and `EnvKey` takes its key by name, so a class reads `@Env('.env')` and a field `@EnvKey(name: 'API_URL')`. Rewrite the annotations by hand: `dart fix --apply` rewrites the `Env` and `EnvKey` constants a package declares, such as `const production = Env(path: '.env.prod')`, but not the arguments written inside an annotation.

  | Removed | Replacement |
  |---|---|
  | `@Env(path: '.env')` | `@Env('.env')` |
  | `@EnvKey('API_URL')` | `@EnvKey(name: 'API_URL')` |
  | `@EnvKey('RETRIES', defaultValue: 3)` | `@EnvKey(name: 'RETRIES', defaultValue: 3)` |

* A lone carriage return ends a line of a `.env` file, as `\r\n` and `\n` do: a file saved with old Mac line ends, as `A=1\rB=2`, sets `A` and `B`, where it was read as one line and refused or read as one value. A file with such line ends gives other constants on the next build, and the line numbers of the build errors count each lone `\r` as a line end, as an editor does.

### Fixes

* The builder writes the part of a class annotated with a constant `Env` declared elsewhere, such as `@production`: it no longer skips a file whose text does not hold `Env(`.
* `@Env(...)` reads a file of the package whose name starts with two dots, as `..env`, and refuses only a path out of the package.

## 2.0.0

### Breaking changes

* A whole number written in hexadecimal past 64 bits, such as `0xFFFFFFFFFFFFFFFF`, now stops the build for an `int` or `num` field, where it was written wrapped as `-1`. Write the signed value, `-1`, or a decimal within 64 bits.
* The messages of a refused line or value no longer quote the value: `the line is not KEY=value`, `the text before = is not a key`, `the value of A goes on after its closing quote`, `the value is not an int`, `item 2 is not an int`, `item 2 is empty`. A tool that matched the old messages must match the new ones; the file, the line, the key and the field are still named.
* The generated part writes invisible, direction and line-breaking characters and lone surrogates as `\u{...}` escapes, so a generated file checked in changes on the next build, with the same values.

### Fixes

* A part no longer raises `text_direction_code_point_in_literal`, and reads as it compiles.
* A lone surrogate in a text or a default keeps its value once the part is saved as UTF-8.
* A secret pasted on the wrong line or under the wrong key no longer ends up in the logs of the build.

## 1.0.1

* Requires `analyzer` 14.8.0, `dart_style` 3.1.14 and `meta` 1.19.0 or later, their latest versions.

## 1.0.0

* Adds `@Env(path:)` and `@EnvKey(name, defaultValue:)`: the builder reads the `.env` file of an `abstract final` class and writes each `static const` field annotated with `@EnvKey` as a constant of `_$<Class>`, in the part of its file, so that `static const String apiUrl = _$Configuration.apiUrl;` is a compile-time constant.
* Writes the part of each file of `lib/` under `lib/gen/env/`, without the `src/features/` or `src/` its path starts with (`lib/src/configuration.dart` declares `part '../gen/env/configuration.g.dart';`), and the same under `test/gen/env/` for the files of `test/`. Refuses a file that declares no part, or one at another path, with the line to write.
* Reads the `.env` file through build_runner, so a change to it runs the build again, once the `build.yaml` of the package declares it in `additional_public_assets`. Stops the build with that line when build_runner does not see the file, and suggests copying `.env.example` when the file does not exist.
* Reads `KEY=value` lines, comments, blank lines, `export KEY=value`, values in single quotes as written and values in double quotes with `\n`, `\r`, `\t`, `\"` and `\\`. Stops the build, with the line, on any other line, on an unknown escape and on a key set twice.
* Reads `String`, `int`, `double`, `num`, `bool`, the enums the file imports, a `List` of one of them from values separated by commas, and each of them nullable. Stops the build with the line, the key, the value and what to write when a value does not read as its type.
* Gives a missing key the `defaultValue` of its `@EnvKey`, then `null` for a nullable field, and stops the build otherwise with the key, the file and the field. An empty value counts as missing, except for a `String` and a `List`.
* Refuses at build time a class that is not `abstract final`, a field that is not `static const`, that does not read its constant of the part or reads the part without `@EnvKey`, an unsupported type, a key that a `.env` file cannot hold, two fields that read one key, a default of another type, and a path outside the package.
* Adds an example in `example/`: a configuration with every type, a default and a nullable field, read from its `.env`.
