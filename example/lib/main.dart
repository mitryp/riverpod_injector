import 'package:riverpod/riverpod.dart';

import 'services.g.dart';

void main() {
  final container = ProviderContainer();

  // Use the generated providers.
  final greeting = container.read(greetingServiceProvider);
  // ignore: avoid_print
  print(greeting.greet('World'));

  final auth = container.read(authServiceProvider);
  // ignore: avoid_print
  print('Auth result: ${auth.authenticate('Alice', 'secret')}');

  container.dispose();
}
