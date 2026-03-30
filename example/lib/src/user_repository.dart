import 'package:riverpod_injector_annotation/riverpod_injector_annotation.dart';

import 'database.dart';
import 'logger.dart';

// -- Service with dependencies: positional and named params -------------------

abstract interface class UserRepository {
  List<String> findAll();
}

/// Demonstrates dependency injection with both positional and named parameters.
///
/// The generated provider resolves `Database` from `databaseProvider` and
/// `Logger` from the injected `loggerProvider` (generated for [AppLogger]).
@injectService
class UserRepositoryImpl implements UserRepository {
  final Database _db;
  final Logger _logger;

  const UserRepositoryImpl(this._db, {required Logger logger})
      : _logger = logger;

  @override
  List<String> findAll() {
    _logger.log('Querying users from ${_db.connectionString}');
    return ['Alice', 'Bob'];
  }
}
