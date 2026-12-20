import 'package:go_router/go_router.dart';

import '../../../domain/models/pengajuan_model.dart';
import '../../features/auth/view_models/auth_view_model.dart';
import '../../features/auth/views/login_screen.dart';
import '../../features/auth/views/splash_screen.dart';
import '../../features/pengajuan/views/pengajuan_detail_screen.dart';
import '../../features/pengajuan/views/pengajuan_form_screen.dart';
import '../../features/pengajuan/views/pengajuan_list_screen.dart';
import '../../features/presensi/views/live_selfie_camera_screen.dart';
import '../../features/presensi/views/presensi_form_screen.dart';
import '../../features/presensi/views/presensi_screen.dart';
import '../../features/profile/views/profile_screen.dart';
import '../../features/riwayat/views/riwayat_rekap_screen.dart';
import '../widgets/main_shell_scaffold.dart';

class AppRoutes {
  const AppRoutes._();

  static const String splash = '/splash';
  static const String login = '/login';
  static const String presensi = '/presensi';
  static const String presensiMasuk = '/presensi/masuk';
  static const String presensiKeluar = '/presensi/keluar';
  static const String presensiSelfie = '/presensi/selfie';
  static const String riwayat = '/riwayat';
  static const String pengajuan = '/pengajuan';
  static const String pengajuanBaru = '/pengajuan/baru';
  static const String pengajuanDetail = '/pengajuan/:id';
  static const String profil = '/profil';

  static String pengajuanDetailPath(String id) => '/pengajuan/$id';
}

GoRouter createAppRouter(AuthViewModel authViewModel) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: authViewModel,
    redirect: (context, state) {
      final location = state.matchedLocation;
      final status = authViewModel.status;

      final isChecking = status == AuthStatus.initial ||
          status == AuthStatus.checking ||
          status == AuthStatus.networkError;

      if (isChecking) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }

      if (status == AuthStatus.unauthenticated) {
        return location == AppRoutes.login ? null : AppRoutes.login;
      }

      if (status == AuthStatus.authenticated) {
        if (location == AppRoutes.splash || location == AppRoutes.login) {
          return AppRoutes.presensi;
        }
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.presensiMasuk,
        builder: (context, state) =>
            const PresensiFormScreen(mode: PresensiMode.masuk),
      ),
      GoRoute(
        path: AppRoutes.presensiKeluar,
        builder: (context, state) =>
            const PresensiFormScreen(mode: PresensiMode.keluar),
      ),
      GoRoute(
        path: AppRoutes.presensiSelfie,
        builder: (context, state) => const LiveSelfieCameraScreen(),
      ),
      GoRoute(
        path: AppRoutes.pengajuanBaru,
        builder: (context, state) => const PengajuanFormScreen(),
      ),
      GoRoute(
        path: AppRoutes.pengajuanDetail,
        builder: (context, state) {
          final id = state.pathParameters['id'] ?? '';
          final initial = state.extra is PengajuanModel
              ? state.extra! as PengajuanModel
              : null;
          return PengajuanDetailScreen(
            pengajuanId: id,
            initialData: initial,
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainShellScaffold(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.presensi,
                builder: (context, state) => const PresensiScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.riwayat,
                builder: (context, state) => const RiwayatRekapScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.pengajuan,
                builder: (context, state) => const PengajuanListScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.profil,
                builder: (context, state) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
