# riverpod_injector_builder

A [build_runner](https://pub.dev/packages/build_runner) code generator that
automatically creates Riverpod `Provider<T>` declarations for service classes
annotated with `@injectService`. Constructor dependencies are resolved from
existing providers in the codebase.

## Setup

Add the dependencies:

```yaml
dependencies:
  riverpod_injector_annotation: ^0.0.1

dev_dependencies:
  riverpod_injector_builder: ^0.0.1
  build_runner: ^2.12.2
```

## Usage

### 1. Define your service

```dart
import 'package:riverpod_injector_annotation/riverpod_injector_annotation.dart';

abstract interface class AuthService {}

@injectService
class AuthServiceImpl implements AuthService {
  final Database db;
  final Config config;

  const AuthServiceImpl(this.db, {required this.config});
}
```

### 2. Run code generation

```sh
dart run build_runner build
```

### 3. Use the generated provider

The builder produces `lib/services.g.dart`:

```dart
// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint

import 'package:riverpod/riverpod.dart';
import 'package:my_app/auth_service.dart';
import 'package:my_app/providers.dart';

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthServiceImpl(
    ref.watch(databaseProvider),
    config: ref.watch(configProvider),
  );
});
```

## Features

- Generates `Provider<T>` declarations with proper `ref.watch(...)` calls for
  each constructor parameter.
- Supports both positional and named parameters.
- Infers the exposed provider type from the `implements` clause, or allows
  explicit control via `@InjectService(asType: MyType)`.
- Resolves dependencies using the analyzer's type system (subtype matching).
- Topologically sorts services so inter-service dependencies are ordered
  correctly.
- Runs after `riverpod_generator` to pick up codegen'd providers.

## Configuration

The builder writes to `lib/services.g.dart` by default. Override the output
path in `build.yaml`:

```yaml
targets:
  $default:
    builders:
      riverpod_injector_builder|riverpod_injector:
        options:
          output: my_providers.g.dart
```

## Error handling

The builder fails with a descriptive message when:

- An annotated class is **abstract**.
- An annotated class has **no unnamed constructor**.
- A class implements **multiple interfaces** without specifying `asType`.
- A constructor dependency **cannot be resolved** (no matching provider).
- A dependency is **ambiguous** (multiple providers match the same type).
- A generated provider name **collides** with an existing provider.
