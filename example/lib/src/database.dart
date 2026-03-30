import 'package:riverpod/riverpod.dart';

/// A simple database client — provided manually via a regular Riverpod provider.
class Database {
  final String connectionString;

  const Database(this.connectionString);
}

/// Manual provider that serves as a dependency for injected services.
final databaseProvider = Provider<Database>(
  (ref) => const Database('postgres://localhost:5432/app'),
);
