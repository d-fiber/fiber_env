<h1 align="center">fiber_env</h1>

<p align="center">
  <strong>Typed constants read from a <code>.env</code> file at build time.</strong>
</p>

<p align="center">
  <a href="https://pub.dev/packages/fiber_env"><img src="https://img.shields.io/pub/v/fiber_env.svg" alt="pub version"></a>
  <a href="https://github.com/d-fiber/fiber_env/actions/workflows/ci.yml"><img src="https://github.com/d-fiber/fiber_env/actions/workflows/ci.yml/badge.svg?branch=main" alt="CI"></a>
  <a href="https://pub.dev/packages/fiber_env/score"><img src="https://img.shields.io/pub/points/fiber_env" alt="pub points"></a>
  <a href="https://github.com/d-fiber/fiber_env/blob/main/LICENSE"><img src="https://img.shields.io/badge/license-proprietary-lightgrey.svg" alt="License"></a>
</p>

<p align="center">
  <a href="https://pub.dev/documentation/fiber_env/latest/">API reference</a> |
  <a href="https://github.com/d-fiber/fiber_env/blob/main/example/lib/src/configuration.dart">Example</a> |
  <a href="https://github.com/d-fiber/fiber_env/blob/main/CHANGELOG.md">Changelog</a>
</p>

You annotate an `abstract final` class with `@Env` and each of its fields with `@EnvKey`, and a builder writes the values of the file as Dart constants, checked against the types of the fields.

> [!WARNING]
> The values end up in the compiled app, in clear. A `.env` file holds configuration, such as the URL of a server or a public key, never a secret the users of the app must not see.

## Features

- **Real constants.** Each field is a `static const`, usable wherever Dart asks for a constant, such as a `const` constructor.
- **Typed values.** `String`, `int`, `double`, `num`, `bool`, your enums, a `List` of one of them, and each of them nullable.
- **Errors at build time.** A missing key, a value of the wrong type or a key set twice stops the build with the line and what to write, instead of failing in the app.
- **Defaults.** `defaultValue` fills a missing key, and a nullable field reads `null`.
- **Rebuilt on change.** build_runner watches the `.env` file and builds again when it changes.

## Installation

```sh
dart pub add fiber_env
dart pub add dev:build_runner
```

The `build.yaml` of the package declares the `.env` file, so that build_runner sees it:

```yaml
additional_public_assets:
  - .env
```

## Quick start

```dart
// lib/src/configuration.dart
import 'package:fiber_env/fiber_env.dart';

part '../gen/env/configuration.g.dart';

@Env('.env')
abstract final class Configuration {
  @EnvKey(name: 'API_URL')
  static const String apiUrl = _$Configuration.apiUrl;
  @EnvKey(name: 'PAGE_SIZE', defaultValue: 20)
  static const int pageSize = _$Configuration.pageSize;
}
```

```sh
dart run build_runner build
```

The build writes `lib/gen/env/configuration.g.dart`, and `Configuration.apiUrl` reads the `API_URL` of the `.env` file.

## Documentation

- [API reference](https://pub.dev/documentation/fiber_env/latest/) for `@Env`, `@EnvKey` and the syntax of the file.
- [Example](https://github.com/d-fiber/fiber_env/blob/main/example/lib/src/configuration.dart) for every type, a default and a nullable field, run by [`example/bin/main.dart`](https://github.com/d-fiber/fiber_env/blob/main/example/bin/main.dart).
- [Changelog](https://github.com/d-fiber/fiber_env/blob/main/CHANGELOG.md) for the changes of each version.

## License

Copyright (C) 2026 Fiber. All rights reserved. The terms are in [LICENSE](https://github.com/d-fiber/fiber_env/blob/main/LICENSE).
