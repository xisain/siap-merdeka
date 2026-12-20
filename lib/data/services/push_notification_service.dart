import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../core/config/app_config.dart';
import '../../ui/core/routing/app_router.dart';
import 'api_client.dart';

/// Top-level background FCM handler required by `firebase_messaging`.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
    // If Laravel sends a data-only payload (no `notification` block), display a
    // local notification so the user still receives an alert in background.
    if (message.notification == null &&
        (message.data['title'] != null || message.data['body'] != null)) {
      final plugin = FlutterLocalNotificationsPlugin();
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      await plugin.initialize(
        settings: const InitializationSettings(android: androidInit),
      );
      await plugin.show(
        id: message.hashCode,
        title: message.data['title']?.toString() ?? 'Pengingat Presensi',
        body: message.data['body']?.toString() ??
            'Ketuk untuk mengisi presensi sekarang.',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            PushNotificationService.androidChannelId,
            PushNotificationService.androidChannelName,
            channelDescription: PushNotificationService.androidChannelDesc,
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
        ),
        payload: jsonEncode(message.data),
      );
    }
  } catch (_) {
    // Ignore if already initialized or unsupported on platform.
  }
}

/// Resolves an incoming FCM `data` payload from Laravel Notification into an
/// in-app GoRouter route so tapping the notification opens the right screen.
String resolveNotificationRoute(Map<String, dynamic> data) {
  final rawRoute = data['route']?.toString().trim();
  if (rawRoute != null && rawRoute.isNotEmpty) {
    const allowedExact = {
      AppRoutes.presensi,
      AppRoutes.presensiMasuk,
      AppRoutes.presensiKeluar,
      AppRoutes.riwayat,
      AppRoutes.pengajuan,
      AppRoutes.pengajuanBaru,
      AppRoutes.profil,
    };
    if (allowedExact.contains(rawRoute) ||
        rawRoute.startsWith('${AppRoutes.pengajuan}/')) {
      return rawRoute;
    }
  }

  final type = data['type']?.toString().trim().toLowerCase();
  switch (type) {
    case 'presensi_masuk':
    case 'reminder_masuk':
    case 'checkin':
      return AppRoutes.presensiMasuk;
    case 'presensi_keluar':
    case 'reminder_keluar':
    case 'checkout':
      return AppRoutes.presensiKeluar;
    case 'pengajuan':
    case 'pengajuan_status':
      final pengajuanId = data['pengajuan_id']?.toString().trim();
      if (pengajuanId != null && pengajuanId.isNotEmpty) {
        return AppRoutes.pengajuanDetailPath(pengajuanId);
      }
      return AppRoutes.pengajuan;
    case 'riwayat':
    case 'rekap':
      return AppRoutes.riwayat;
    default:
      return AppRoutes.presensi;
  }
}

/// Handles Firebase Cloud Messaging (FCM) permissions, foreground local
/// notification banners, deep-link routing on tap, and FCM token sync
/// to the Laravel backend.
class PushNotificationService extends ChangeNotifier {
  PushNotificationService({
    required this._apiClient,
    this._onNavigate,
  });

  static const String androidChannelId = 'presensi_reminder_channel';
  static const String androidChannelName = 'Pengingat Presensi';
  static const String androidChannelDesc =
      'Notifikasi pengingat presensi masuk, presensi keluar, dan status pengajuan.';
  static const String broadcastTopic = 'presensi_all';

  final ApiClient _apiClient;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  void Function(String route)? _onNavigate;
  String? _pendingRoute;
  String? _fcmToken;
  String? _lastTokenError;
  bool _initialized = false;
  bool _permissionGranted = false;
  String _syncStatus = 'Belum disinkronkan';

  String? get fcmToken => _fcmToken;
  String? get pendingRoute => _pendingRoute;
  bool get isPermissionGranted => _permissionGranted;
  String get syncStatus => _syncStatus;

  void setOnNavigate(void Function(String route)? callback) {
    _onNavigate = callback;
  }

  /// Consumes any deep-link route queued before the user finished logging in.
  String? takePendingRoute() {
    final route = _pendingRoute;
    _pendingRoute = null;
    return route;
  }

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    final messaging = FirebaseMessaging.instance;

    if (kIsWeb) {
      try {
        final settings = await messaging.getNotificationSettings();
        _permissionGranted =
            settings.authorizationStatus == AuthorizationStatus.authorized ||
                settings.authorizationStatus == AuthorizationStatus.provisional;
      } catch (_) {
        // Ignore if browser does not support Notification API.
      }

      FirebaseMessaging.onMessage.listen((_) {
        // Foreground web messages arrive here; background messages are handled
        // by web/firebase-messaging-sw.js.
      });

      if (_permissionGranted) {
        _fcmToken = await _safeGetToken();
      }

      // ignore: deprecated_member_use
      messaging.onTokenRefresh.listen((newToken) {
        _fcmToken = newToken;
        syncTokenToBackend();
      });

      notifyListeners();
      return;
    }

    // 1. Initialize local notifications & Android high-importance channel
    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings();
    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      ),
      onDidReceiveNotificationResponse: _onLocalNotificationTap,
    );

    if (Platform.isAndroid) {
      final androidPlugin =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          androidChannelId,
          androidChannelName,
          description: androidChannelDesc,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );
    }

    await messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // 2. Subscribe to global reminder topic for broadcast reminders from Laravel
    try {
      await messaging.subscribeToTopic(broadcastTopic);
    } catch (_) {
      // Ignore topic subscription error when offline.
    }

    // 3. Listen for foreground messages and display clickable local banner
    FirebaseMessaging.onMessage.listen(_showForegroundNotification);

    // 4. Listen for background notification taps
    FirebaseMessaging.onMessageOpenedApp.listen((message) {
      _handleRemoteMessageTap(message.data);
    });

    // 5. Check if app was launched from a terminated state via notification tap
    final initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleRemoteMessageTap(initialMessage.data);
    }

    // 6. Fetch initial token & listen for token refresh
    try {
      // ignore: deprecated_member_use
      _fcmToken = await messaging.getToken();
    } catch (_) {
      // Token may be unavailable while offline; onTokenRefresh will fire later.
    }

    // ignore: deprecated_member_use
    messaging.onTokenRefresh.listen((newToken) {
      _fcmToken = newToken;
      syncTokenToBackend();
    });

    notifyListeners();
  }

  /// Requests OS notification permission AFTER the Activity UI is attached
  /// (critical for Android 13–16 so the permission dialog actually displays).
  Future<bool> requestPermissions() async {
    if (!_initialized) return false;

    try {
      if (!kIsWeb && Platform.isAndroid) {
        final androidPlugin =
            _localNotifications.resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>();
        final granted = await androidPlugin?.requestNotificationsPermission();
        if (granted != null) {
          _permissionGranted = granted;
        }
      }

      final settings = await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      _permissionGranted =
          settings.authorizationStatus == AuthorizationStatus.authorized ||
              settings.authorizationStatus == AuthorizationStatus.provisional;
    } catch (_) {
      // Keep previous status on unexpected platform error.
    }

    notifyListeners();
    return _permissionGranted;
  }

  /// Sends the device's FCM token to Laravel (`POST /api/v1/auth/fcm-token`).
  Future<bool> syncTokenToBackend() async {
    if (!_initialized) {
      _syncStatus = 'Layanan FCM belum terinisialisasi';
      notifyListeners();
      return false;
    }

    if (kIsWeb && !_permissionGranted) {
      final granted = await requestPermissions();
      if (!granted) {
        _syncStatus = 'Izin notifikasi browser belum diaktifkan';
        notifyListeners();
        return false;
      }
    }

    final token = _fcmToken ?? await _safeGetToken();
    if (token == null || token.isEmpty) {
      if (kIsWeb) {
        _syncStatus =
            _lastTokenError != null && _lastTokenError!.contains('VAPID')
                ? _lastTokenError!
                : 'Token FCM Web belum tersedia (cek izin notifikasi/HTTPS browser)';
      } else {
        _syncStatus = 'Token FCM belum tersedia (cek koneksi/Google Play)';
      }
      notifyListeners();
      return false;
    }
    _fcmToken = token;

    final platform = kIsWeb
        ? 'web'
        : (Platform.isIOS ? 'ios' : 'android');

    try {
      await _apiClient.dio.post<void>(
        '/auth/fcm-token',
        data: {
          'fcm_token': token,
          'platform': platform,
        },
      );
      _syncStatus = 'Aktif & tersinkronisasi ke server';
      notifyListeners();
      return true;
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      // Fallback when Laravel validation still restricts platform to android|ios.
      if (kIsWeb && code == 422) {
        try {
          await _apiClient.dio.post<void>(
            '/auth/fcm-token',
            data: {'fcm_token': token},
          );
          _syncStatus = 'Aktif & tersinkronisasi ke server';
          notifyListeners();
          return true;
        } catch (_) {
          // Fall through to standard error handling.
        }
      }
      _syncStatus = code != null
          ? 'Gagal sinkronisasi (HTTP $code)'
          : 'Gagal sinkronisasi (jaringan)';
      notifyListeners();
      return false;
    } catch (_) {
      _syncStatus = 'Gagal sinkronisasi token';
      notifyListeners();
      return false;
    }
  }

  /// Displays an immediate local test notification on the device so the user
  /// can verify Android OS permission, notification channel, and tap deep-link.
  Future<void> showTestLocalNotification() async {
    if (kIsWeb || !_initialized) return;
    await requestPermissions();
    await _localNotifications.show(
      id: 99001,
      title: 'Tes Notifikasi Presensi',
      body: 'Ketuk notifikasi ini untuk langsung membuka halaman Presensi Masuk.',
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          androidChannelId,
          androidChannelName,
          channelDescription: androidChannelDesc,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: jsonEncode({
        'type': 'presensi_masuk',
        'route': AppRoutes.presensiMasuk,
      }),
    );
  }

  Future<String?> _safeGetToken() async {
    _lastTokenError = null;
    try {
      if (kIsWeb) {
        final vapidKey = AppConfig.fcmWebVapidKey.trim();
        if (vapidKey.isEmpty) {
          _lastTokenError = 'VAPID key Web FCM belum dikonfigurasi';
          return null;
        }
        // ignore: deprecated_member_use
        return await FirebaseMessaging.instance.getToken(vapidKey: vapidKey);
      }
      // ignore: deprecated_member_use
      return await FirebaseMessaging.instance.getToken();
    } catch (e) {
      _lastTokenError = e.toString();
      return null;
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    final title = notification?.title ??
        message.data['title']?.toString() ??
        'Pengingat Presensi';
    final body = notification?.body ??
        message.data['body']?.toString() ??
        'Ketuk untuk mengisi presensi sekarang.';

    await _localNotifications.show(
      id: message.hashCode,
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          androidChannelId,
          androidChannelName,
          channelDescription: androidChannelDesc,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(),
      ),
      payload: jsonEncode(message.data),
    );
  }

  void _onLocalNotificationTap(NotificationResponse response) {
    final rawPayload = response.payload;
    if (rawPayload == null || rawPayload.isEmpty) {
      _dispatchRoute(AppRoutes.presensi);
      return;
    }
    try {
      final decoded = jsonDecode(rawPayload);
      if (decoded is Map<String, dynamic>) {
        _handleRemoteMessageTap(decoded);
        return;
      }
    } catch (_) {
      // Fallback to default route if payload is not JSON.
    }
    _dispatchRoute(AppRoutes.presensi);
  }

  void _handleRemoteMessageTap(Map<String, dynamic> data) {
    final route = resolveNotificationRoute(data);
    _dispatchRoute(route);
  }

  void _dispatchRoute(String route) {
    final callback = _onNavigate;
    if (callback != null) {
      callback(route);
    } else {
      _pendingRoute = route;
    }
  }
}
