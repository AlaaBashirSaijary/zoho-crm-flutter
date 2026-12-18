import 'data_center.dart';

/// Build-time configuration, injected with `--dart-define-from-file=env.json`.
/// Nothing secret is committed: copy `env.example.json` to `env.json`
/// (git-ignored) and fill it in. With no credentials the app runs in mock mode.
class AppConfig {
  const AppConfig({
    required this.clientId,
    required this.clientSecret,
    required this.dataCenter,
    required this.forceMock,
  });

  factory AppConfig.fromEnvironment() => AppConfig(
    clientId: const String.fromEnvironment('ZOHO_CLIENT_ID'),
    clientSecret: const String.fromEnvironment('ZOHO_CLIENT_SECRET'),
    dataCenter: DataCenter.fromCode(
      const String.fromEnvironment('ZOHO_DATA_CENTER', defaultValue: 'US'),
    ),
    forceMock: const bool.fromEnvironment('USE_MOCK'),
  );

  final String clientId;
  final String clientSecret;
  final DataCenter dataCenter;
  final bool forceMock;

  bool get hasCredentials => clientId.isNotEmpty && clientSecret.isNotEmpty;

  /// Mock/offline mode is used when forced, or when credentials are missing.
  bool get useMock => forceMock || !hasCredentials;
}
