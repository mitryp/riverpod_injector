import 'package:riverpod_injector_annotation/riverpod_injector_annotation.dart';

import 'config.dart';
import 'user_repository.dart';

// -- Service with asType: multiple implements ---------------------------------

abstract interface class Disposable {
  void dispose();
}

abstract interface class AuthService {
  bool authenticate(String username, String password);
}

/// Implements multiple interfaces, so `asType` is required to tell the
/// generator which type to expose. The generated provider will be
/// `Provider<AuthService>`.
@InjectService(asType: AuthService)
class AuthServiceImpl implements AuthService, Disposable {
  final UserRepository _users;
  final AppConfig _config;

  const AuthServiceImpl(this._users, this._config);

  @override
  bool authenticate(String username, String password) {
    if (_config.debugMode) {
      // ignore: avoid_print
      print('Authenticating $username...');
    }
    final knownUsers = _users.findAll();
    return knownUsers.contains(username) && password.isNotEmpty;
  }

  @override
  void dispose() {
    // cleanup
  }
}
