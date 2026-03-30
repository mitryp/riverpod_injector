import 'package:riverpod_injector_annotation/riverpod_injector_annotation.dart';

// -- Simple service: no dependencies, no interface ----------------------------

/// When there is no `implements` clause and no `asType`, the generated provider
/// exposes the concrete class type: `Provider<GreetingService>`.
@injectService
class GreetingService {
  const GreetingService();

  String greet(String name) => 'Hello, $name!';
}
