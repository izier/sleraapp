import '../../core/config/cloud_functions_config.dart';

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
    apiBaseUrl: CloudFunctionsConfig.baseUrl,
    enableLogging: true,
    enableAnalytics: false,
  );

  static EnvConfig prod() => const EnvConfig(
    environment: 'prod',
    apiBaseUrl: CloudFunctionsConfig.baseUrl,
    enableLogging: false,
    enableAnalytics: true,
  );
}
