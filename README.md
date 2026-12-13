# fiber_env

[![pub package](https://img.shields.io/pub/v/fiber_env.svg)](https://pub.dev/packages/fiber_env)
[![CI](https://github.com/d-fiber/fiber_env/actions/workflows/ci.yml/badge.svg)](https://github.com/d-fiber/fiber_env/actions/workflows/ci.yml)

Typed constants read from a `.env` file at build time.

You annotate an `abstract final` class with `@Env` and each of its fields with `@EnvKey`, and a builder writes the values of the file as Dart constants, checked against the types of the fields. A missing key or a value of the wrong type stops the build instead of failing in the app.

> [!WARNING]
> The values end up in the compiled app, in clear. A `.env` file holds configuration, such as the URL of a server or a public key, never a secret the users of the app must not see.

## Installation

```sh
dart pub add fiber_env
dart pub add dev:build_runner
```

The `build.yaml` of the package declares the `.env` file, so that build_runner sees it and builds again when it changes:

```yaml
additional_public_assets:
  - .env
```

## Usage

```dart
import 'package:fiber_env/fiber_env.dart';

part '../gen/env/configuration.g.dart';

@Env(path: '.env')
abstract final class Configuration {
  @EnvKey('API_URL')
  static const String apiUrl = _$Configuration.apiUrl;

  @EnvKey('PAGE_SIZE', defaultValue: 20)
  static const int pageSize = _$Configuration.pageSize;
}
```

Then `dart run build_runner build` writes `lib/gen/env/configuration.g.dart`. See [`example/bin/main.dart`](https://github.com/d-fiber/fiber_env/blob/main/example/bin/main.dart) and its [configuration](https://github.com/d-fiber/fiber_env/blob/main/example/lib/src/configuration.dart) for every type, a default and a nullable field.

The changes are in [CHANGELOG.md](https://github.com/d-fiber/fiber_env/blob/main/CHANGELOG.md).
