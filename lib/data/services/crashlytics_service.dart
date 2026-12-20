import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Centralized wrapper around Firebase Crashlytics for fatal/non-fatal error
/// reporting and user session tagging.
class CrashlyticsService {
  CrashlyticsService({FirebaseCrashlytics? instance})
      : _crashlytics = instance;

  final FirebaseCrashlytics? _crashlytics;
  bool _initialized = false;

  FirebaseCrashlytics? get _instance {
    if (!_initialized) return null;
    return _crashlytics ?? FirebaseCrashlytics.instance;
  }

  /// Attaches global Flutter & Dart async error handlers to Crashlytics.
  Future<void> initialize() async {
    if (kIsWeb) return;
    _initialized = true;
    final crashlytics = _instance;
    if (crashlytics == null) return;

    await crashlytics.setCrashlyticsCollectionEnabled(!kDebugMode);

    FlutterError.onError = (errorDetails) {
      crashlytics.recordFlutterFatalError(errorDetails);
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      crashlytics.recordError(error, stack, fatal: true);
      return true;
    };
  }

  Future<void> setUserContext({
    required String userId,
    String? username,
    String? roleSlug,
  }) async {
    final crashlytics = _instance;
    if (crashlytics == null) return;
    await crashlytics.setUserIdentifier(userId);
    if (username != null) {
      await crashlytics.setCustomKey('username', username);
    }
    if (roleSlug != null) {
      await crashlytics.setCustomKey('role', roleSlug);
    }
  }

  Future<void> clearUserContext() async {
    final crashlytics = _instance;
    if (crashlytics == null) return;
    await crashlytics.setUserIdentifier('');
  }

  Future<void> recordNonFatal(
    Object error,
    StackTrace stack, {
    String? reason,
  }) async {
    final crashlytics = _instance;
    if (crashlytics == null) return;
    await crashlytics.recordError(error, stack, reason: reason, fatal: false);
  }
}
