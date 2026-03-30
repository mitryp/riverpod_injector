// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint

import 'package:riverpod/riverpod.dart';
import 'package:example/src/greeting_service.dart';
import 'package:example/src/logger.dart';
import 'package:example/src/config.dart';
import 'package:example/src/user_repository.dart';
import 'package:example/src/database.dart';
import 'package:example/src/auth_service.dart';

final greetingServiceProvider = Provider<GreetingService>((ref) {
  return GreetingService();
});

final loggerProvider = Provider<Logger>((ref) {
  return AppLogger(
    ref.watch(appConfigProvider),
  );
});

final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepositoryImpl(
    ref.watch(databaseProvider),
    logger: ref.watch(loggerProvider),
  );
});

final authServiceProvider = Provider<AuthService>((ref) {
  return AuthServiceImpl(
    ref.watch(userRepositoryProvider),
    ref.watch(appConfigProvider),
  );
});
