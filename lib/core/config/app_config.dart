/// Application-wide configuration resolved from compile-time defines.
///
/// Use `--dart-define-from-file=env/staging.json` or
/// `--dart-define-from-file=env/prod.json` when running or building.
class AppConfig {
  const AppConfig._();

  static const String appEnv = String.fromEnvironment(
    'APP_ENV',
    defaultValue: 'staging',
  );

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://staging-pkm.punyasain.my.id/api/v1',
  );

  static const String fcmWebVapidKey = String.fromEnvironment(
    'FCM_WEB_VAPID_KEY',
    defaultValue: '',
  );

  static bool get isStaging => appEnv.toLowerCase() == 'staging';
  static bool get isProd => appEnv.toLowerCase() == 'prod';

  static String get appTitle =>
      isStaging ? 'SIAP MERDEKA (Staging)' : 'SIAP MERDEKA';

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 20);
  static const Duration sendTimeout = Duration(seconds: 30);
}
