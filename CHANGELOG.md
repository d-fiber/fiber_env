## 1.0.2

* Refuses a whole number written in hexadecimal past 64 bits, such as `0xFFFFFFFFFFFFFFFF`, instead of writing it wrapped as `-1`.
* Writes escaped, as `\u{...}`, every invisible, direction or line-breaking character and every lone surrogate of a text, so that a part reads as it compiles, raises no warning and keeps its values once saved as UTF-8.
* Leaves the values out of the messages of a refused line or value, which name the file, the line and the key: a secret pasted by mistake no longer ends up in the logs of the build.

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
