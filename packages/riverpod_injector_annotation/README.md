# riverpod_injector_annotation

Annotations for [riverpod_injector_builder](https://pub.dev/packages/riverpod_injector_builder),
a code generation tool that automatically creates Riverpod provider declarations
for annotated service classes.

## Usage

Add the dependency:

```yaml
dependencies:
  riverpod_injector_annotation: ^0.0.1
```

Annotate service classes with `@injectService` (or `@InjectService()`):

```dart
import 'package:riverpod_injector_annotation/riverpod_injector_annotation.dart';

@injectService
class ServiceImpl implements Service {
  const ServiceImpl();
}
```

## Annotation API

### `@injectService` / `@InjectService()`

Marks a concrete class for automatic provider generation.

**Parameters:**

| Parameter | Type | Description |
|---|---|---|
| `asType` | `Type?` | The type the generated provider should expose. |

### Exposed type resolution

The generated provider's type is determined by the following priority:

1. **`asType`** — if provided, the provider exposes this type.
2. **Single `implements`** — if the class implements exactly one interface,
   that interface is used.
3. **Concrete class** — otherwise, the class itself is used.

### Examples

```dart
// Provider<ServiceImpl>
@injectService
class ServiceImpl {
  const ServiceImpl();
}

// Provider<Service> (inferred from single implements)
@injectService
class ServiceImpl implements Service {
  const ServiceImpl();
}

// Provider<MyApi> (explicit asType)
@InjectService(asType: MyApi)
class MyApiImpl implements MyApi, Disposable {
  const MyApiImpl();
}
```

### Constraints

- The annotated class must be **concrete** (not `abstract`).
- The class must have an **unnamed constructor**.
- If the class implements **multiple interfaces**, `asType` must be specified.
