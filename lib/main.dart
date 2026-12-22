import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/config/app_config.dart';
import 'core/config/firebase_web_options.dart';
import 'data/repositories/absensi_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/pengajuan_repository.dart';
import 'data/services/absensi_service.dart';
import 'data/services/api_client.dart';
import 'data/services/attachment_picker_service.dart';
import 'data/services/auth_service.dart';
import 'data/services/camera_selfie_service.dart';
import 'data/services/crashlytics_service.dart';
import 'data/services/device_info_service.dart';
import 'data/services/location_service.dart';
import 'data/services/pengajuan_service.dart';
import 'data/services/push_notification_service.dart';
import 'data/services/secure_storage_service.dart';
import 'ui/core/routing/app_router.dart';
import 'ui/core/theme/app_theme.dart';
import 'ui/features/auth/view_models/auth_view_model.dart';
import 'ui/features/pengajuan/view_models/pengajuan_view_model.dart';
import 'ui/features/presensi/view_models/presensi_view_model.dart';
import 'ui/features/riwayat/view_models/riwayat_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final crashlyticsService = CrashlyticsService();
  var firebaseReady = false;
  try {
    if (kIsWeb) {
      await Firebase.initializeApp(options: firebaseWebOptions);
    } else {
      await Firebase.initializeApp();
    }
    firebaseReady = true;
    if (!kIsWeb) {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    }
    await crashlyticsService.initialize();
  } catch (_) {
    // Allow app to continue gracefully on platforms without Firebase config.
  }

  final storageService = FlutterSecureStorageService();
  final deviceInfoService = PlatformDeviceInfoService();
  final locationService = const GeolocatorLocationService();
  final selfieService = ImagePickerSelfieService();
  final attachmentPicker = const FilePickerAttachmentService();

  final apiClient = ApiClient(storageService: storageService);
  final authService = DioAuthService(apiClient: apiClient);
  final absensiService = DioAbsensiService(apiClient: apiClient);
  final pengajuanService = DioPengajuanService(apiClient: apiClient);
  final pushNotificationService = PushNotificationService(apiClient: apiClient);

  final authRepository = AuthRepository(
    authService: authService,
    storageService: storageService,
    deviceInfoService: deviceInfoService,
  );
  final absensiRepository = AbsensiRepository(
    absensiService: absensiService,
    storageService: storageService,
    locationService: locationService,
    selfieService: selfieService,
  );
  final pengajuanRepository = PengajuanRepository(
    pengajuanService: pengajuanService,
    attachmentPicker: attachmentPicker,
    storageService: storageService,
  );

  final authViewModel = AuthViewModel(authRepository: authRepository);
  final presensiViewModel = PresensiViewModel(repository: absensiRepository);
  final riwayatViewModel = RiwayatViewModel(repository: absensiRepository);
  final pengajuanViewModel =
      PengajuanViewModel(repository: pengajuanRepository);

  final router = createAppRouter(authViewModel);

  void navigateFromNotification(String route) {
    if (authViewModel.status != AuthStatus.authenticated) {
      return;
    }
    if (route == AppRoutes.presensiMasuk ||
        route == AppRoutes.presensiKeluar) {
      router.go(AppRoutes.presensi);
      router.push(route);
    } else if (route.startsWith('${AppRoutes.pengajuan}/')) {
      router.go(AppRoutes.pengajuan);
      router.push(route);
    } else {
      router.go(route);
    }
  }

  if (firebaseReady) {
    await pushNotificationService.initialize();
  }

  authViewModel.addListener(() {
    if (authViewModel.status == AuthStatus.authenticated) {
      final user = authViewModel.user;
      if (user != null) {
        crashlyticsService.setUserContext(
          userId: user.id,
          username: user.username,
          roleSlug: user.role?.slug,
        );
      }
      pushNotificationService.requestPermissions().then((_) {
        pushNotificationService.syncTokenToBackend();
      });
      pushNotificationService.setOnNavigate(navigateFromNotification);
      final pending = pushNotificationService.takePendingRoute();
      if (pending != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          navigateFromNotification(pending);
        });
      }
    } else if (authViewModel.status == AuthStatus.unauthenticated) {
      pushNotificationService.setOnNavigate(null);
      presensiViewModel.clear();
      riwayatViewModel.clear();
      pengajuanViewModel.clear();
      crashlyticsService.clearUserContext();
    }
  });
  apiClient.setOnUnauthorized(authViewModel.handleUnauthorized);

  runApp(
    AbsenPkmApp(
      apiClient: apiClient,
      storageService: storageService,
      crashlyticsService: crashlyticsService,
      pushNotificationService: pushNotificationService,
      authRepository: authRepository,
      absensiRepository: absensiRepository,
      pengajuanRepository: pengajuanRepository,
      authViewModel: authViewModel,
      presensiViewModel: presensiViewModel,
      riwayatViewModel: riwayatViewModel,
      pengajuanViewModel: pengajuanViewModel,
      router: router,
    ),
  );
}

class AbsenPkmApp extends StatelessWidget {
  const AbsenPkmApp({
    super.key,
    required this.apiClient,
    required this.storageService,
    required this.crashlyticsService,
    required this.pushNotificationService,
    required this.authRepository,
    required this.absensiRepository,
    required this.pengajuanRepository,
    required this.authViewModel,
    required this.presensiViewModel,
    required this.riwayatViewModel,
    required this.pengajuanViewModel,
    required this.router,
  });

  final ApiClient apiClient;
  final SecureStorageService storageService;
  final CrashlyticsService crashlyticsService;
  final PushNotificationService pushNotificationService;
  final AuthRepository authRepository;
  final AbsensiRepository absensiRepository;
  final PengajuanRepository pengajuanRepository;
  final AuthViewModel authViewModel;
  final PresensiViewModel presensiViewModel;
  final RiwayatViewModel riwayatViewModel;
  final PengajuanViewModel pengajuanViewModel;
  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<SecureStorageService>.value(value: storageService),
        Provider<ApiClient>.value(value: apiClient),
        Provider<CrashlyticsService>.value(value: crashlyticsService),
        ChangeNotifierProvider<PushNotificationService>.value(
          value: pushNotificationService,
        ),
        Provider<AuthRepository>.value(value: authRepository),
        Provider<AbsensiRepository>.value(value: absensiRepository),
        Provider<PengajuanRepository>.value(value: pengajuanRepository),
        ChangeNotifierProvider<AuthViewModel>.value(value: authViewModel),
        ChangeNotifierProvider<PresensiViewModel>.value(
          value: presensiViewModel,
        ),
        ChangeNotifierProvider<RiwayatViewModel>.value(
          value: riwayatViewModel,
        ),
        ChangeNotifierProvider<PengajuanViewModel>.value(
          value: pengajuanViewModel,
        ),
      ],
      child: MaterialApp.router(
        title: AppConfig.appTitle,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        routerConfig: router,
        builder: (context, child) {
          Widget content = child ?? const SizedBox.shrink();
          if (AppConfig.isStaging) {
            content = Banner(
              message: 'STAGING',
              location: BannerLocation.topEnd,
              color: const Color(0xFFD97706),
              textStyle: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 11,
                letterSpacing: 0.8,
                color: Colors.white,
              ),
              child: content,
            );
          }

          if (!kIsWeb) return content;
          return LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth <= 600) {
                return SizedBox.expand(child: content);
              }
              return ColoredBox(
                color: const Color(0xFFE2E8F0),
                child: Center(
                  child: Container(
                    height: double.infinity,
                    constraints: const BoxConstraints(maxWidth: 520),
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceBackground,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF0F172A).withValues(alpha: 0.12),
                          blurRadius: 32,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: content,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
