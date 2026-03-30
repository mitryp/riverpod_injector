import 'package:riverpod_injector_annotation/riverpod_injector_annotation.dart';

import 'config.dart';

// -- Simple service: single implements, type inferred automatically -----------

abstract interface class Logger {
  void log(String message);
}

/// The generated provider will be `Provider<Logger>` — the interface type is
/// inferred from the single `implements` clause.
@injectService
class AppLogger implements Logger {
  final AppConfig _config;

  const AppLogger(this._config);

  @override
  void log(String message) {
    if (_config.debugMode) {
      // ignore: avoid_print
      print('[LOG] $message');
    }
  }
}
