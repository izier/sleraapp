class EnvConfig {
  const EnvConfig({
    required this.environment,
    required this.apiBaseUrl,
    required this.enableLogging,
    required this.enableAnalytics,
  });
  final String environment;
  final String apiBaseUrl;
  final bool enableLogging;
  final bool enableAnalytics;

  static EnvConfig dev() => const EnvConfig(
    environment: 'dev',
    apiBaseUrl: 'https://dev.api.slera.app',
    enableLogging: true,
    enableAnalytics: false,
  );

  static EnvConfig prod() => const EnvConfig(
    environment: 'prod',
    apiBaseUrl: 'https://api.slera.app',
    enableLogging: false,
    enableAnalytics: true,
  );
}
