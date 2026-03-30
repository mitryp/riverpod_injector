import 'package:riverpod/riverpod.dart';

/// Application configuration.
class AppConfig {
  final String apiBaseUrl;
  final bool debugMode;

  const AppConfig({required this.apiBaseUrl, required this.debugMode});
}

/// Manual provider for app configuration.
final appConfigProvider = Provider<AppConfig>(
  (ref) => const AppConfig(
    apiBaseUrl: 'https://api.example.com',
    debugMode: true,
  ),
);
