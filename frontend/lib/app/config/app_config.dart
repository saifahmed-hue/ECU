/// Application-wide configuration values.
class AppConfig {
  AppConfig._();

  static const String appTitle = 'ECU Course Registration';

  static String get apiBaseUrl {
    const configuredUrl = String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: '',
    );
    if (configuredUrl.isNotEmpty) return configuredUrl;
    return 'http://127.0.0.1:3000';
  }
}
