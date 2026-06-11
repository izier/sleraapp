class CloudFunctionsConfig {
  const CloudFunctionsConfig._();

  static const _defaultBaseUrl =
      'https://asia-southeast2-bumbu-351fc.cloudfunctions.net';

  static const baseUrl = String.fromEnvironment(
    'BUMBU_FUNCTIONS_BASE_URL',
    defaultValue: _defaultBaseUrl,
  );

  static String endpoint(String functionName) {
    final normalizedName = functionName.trim().replaceAll(RegExp(r'^/+'), '');
    return '$baseUrl/$normalizedName';
  }
}
