import 'package:absen_pkm/core/errors/api_exception.dart';
import 'package:absen_pkm/data/repositories/auth_repository.dart';
import 'package:absen_pkm/domain/models/user_model.dart';
import 'package:absen_pkm/ui/core/theme/app_theme.dart';
import 'package:absen_pkm/ui/features/auth/view_models/auth_view_model.dart';
import 'package:absen_pkm/ui/features/auth/views/login_screen.dart';
import 'package:absen_pkm/ui/features/auth/views/splash_screen.dart';
import 'package:absen_pkm/ui/features/profile/views/profile_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'ui/features/auth/auth_view_model_test.dart';

Widget _wrapWithAuth(AuthViewModel vm, Widget child) {
  return ChangeNotifierProvider<AuthViewModel>.value(
    value: vm,
    child: MaterialApp(
      theme: AppTheme.light(),
      home: child,
    ),
  );
}

void main() {
  testWidgets('SplashScreen shows retry button on network error',
      (WidgetTester tester) async {
    final storage = FakeSecureStorageService()..token = 'saved-token';
    final authService = FakeAuthService()
      ..onFetchMe = () async {
        throw const ApiException(
          message: 'Tidak dapat terhubung ke server.',
          isNetworkError: true,
        );
      };
    final vm = AuthViewModel(
      authRepository: AuthRepository(
        authService: authService,
        storageService: storage,
        deviceInfoService: FakeDeviceInfoService(),
      ),
    );

    await tester.pumpWidget(_wrapWithAuth(vm, const SplashScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Coba Lagi'), findsOneWidget);
    expect(storage.token, 'saved-token');
  });

  testWidgets('LoginScreen validates empty fields and displays server 422',
      (WidgetTester tester) async {
    final storage = FakeSecureStorageService();
    final authService = FakeAuthService()
      ..onLogin = (u, p, d) async {
        throw const ApiException(
          statusCode: 422,
          message: 'Kredensial tidak valid.',
          fieldErrors: {
            'username': ['Username atau password salah.'],
          },
        );
      };
    final vm = AuthViewModel(
      authRepository: AuthRepository(
        authService: authService,
        storageService: storage,
        deviceInfoService: FakeDeviceInfoService(),
      ),
    );

    await tester.pumpWidget(_wrapWithAuth(vm, const LoginScreen()));

    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pump();

    expect(find.text('Username wajib diisi.'), findsOneWidget);
    expect(find.text('Password wajib diisi.'), findsOneWidget);

    await tester.enterText(
      find.byKey(const Key('login_username_field')),
      'budi.santoso',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      'salah123',
    );
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    expect(find.text('Username atau password salah.'), findsWidgets);
  });

  testWidgets('ProfileScreen displays user details and confirms logout-all',
      (WidgetTester tester) async {
    final storage = FakeSecureStorageService()..token = 'active-token';
    final authService = FakeAuthService()
      ..onFetchMe = () async => const UserModel(
            id: 'u1',
            name: 'Budi Santoso',
            username: 'budi.santoso',
            email: 'budi@pkm-merdeka.go.id',
            role: RoleModel(id: 'r1', nama: 'Pegawai', slug: 'pegawai'),
            pegawai: PegawaiModel(
              id: 'p1',
              nama: 'Budi Santoso',
              nip: '199001012020011001',
              shiftTim: 'A',
              shiftTimLabel: 'Tim A',
              jabatan: JabatanModel(id: 'j1', namaJabatan: 'Perawat'),
              unit: UnitModel(id: 'un1', namaUnit: 'Poli Umum'),
            ),
          );
    final vm = AuthViewModel(
      authRepository: AuthRepository(
        authService: authService,
        storageService: storage,
        deviceInfoService: FakeDeviceInfoService(),
      ),
    );
    await vm.checkSession();

    await tester.pumpWidget(_wrapWithAuth(vm, const ProfileScreen()));

    expect(find.text('Budi Santoso'), findsOneWidget);
    expect(find.text('@budi.santoso'), findsOneWidget);
    expect(find.text('199001012020011001'), findsOneWidget);
    expect(find.text('Perawat'), findsOneWidget);
    expect(find.text('Poli Umum'), findsOneWidget);
    expect(find.text('Tim A'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('profile_logout_all_button')),
      200,
    );
    await tester.tap(find.byKey(const Key('profile_logout_all_button')));
    await tester.pumpAndSettle();

    expect(find.text('Keluar dari Semua Perangkat?'), findsOneWidget);
    await tester.tap(find.text('Keluar Semua'));
    await tester.pumpAndSettle();

    expect(authService.logoutAllCalls, 1);
    expect(vm.status, AuthStatus.unauthenticated);
  });
}
