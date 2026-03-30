# Riverpod Injector

A code generation tool for [Riverpod](https://riverpod.dev/) that automatically
creates `Provider<T>` declarations for annotated service classes, resolving
constructor dependencies from existing providers in the codebase.

## Packages

| Package | Description |
|---|---|
| [riverpod_injector_annotation](packages/riverpod_injector_annotation/) | Annotations for marking injectable service classes. |
| [riverpod_injector_builder](packages/riverpod_injector_builder/) | Code generator that produces Riverpod provider declarations. |

## Quick Start

1. Add the dependencies:

```yaml
# pubspec.yaml
dependencies:
  riverpod_injector_annotation: ^0.0.1

dev_dependencies:
  riverpod_injector_builder: ^0.0.1
  build_runner: ^2.12.2
```

2. Annotate your service classes:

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

3. Run code generation:

```sh
dart run build_runner build
```

This generates a `lib/services.g.dart` file with provider declarations like:

```dart
final authServiceProvider = Provider<AuthService>((ref) {
  return AuthServiceImpl(
    ref.watch(databaseProvider),
    config: ref.watch(configProvider),
  );
});
```

## How It Works

The builder runs **after** `riverpod_generator` (via `required_inputs: [".g.dart"]`)
and follows a 5-phase pipeline:

1. **Classify** — regex pre-filter to identify service and provider files.
2. **Analyze Providers** — extract `ProviderInfo` from top-level variables
   typed as `ProviderBase<T>` subtypes.
3. **Analyze Services** — extract `ServiceInfo` from `@InjectService`-annotated
   classes, including constructor parameters and exposed type.
4. **Resolve Dependencies** — match each constructor parameter type to an
   existing provider using the analyzer's type system, with topological sorting
   for inter-service dependencies.
5. **Generate Code** — emit `Provider<T>` declarations into `services.g.dart`.

## Example

See the [example](example/) project for a working setup.
