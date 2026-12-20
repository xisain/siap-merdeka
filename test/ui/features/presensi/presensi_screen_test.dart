import 'package:absen_pkm/data/repositories/absensi_repository.dart';
import 'package:absen_pkm/data/repositories/auth_repository.dart';
import 'package:absen_pkm/data/services/camera_selfie_service.dart';
import 'package:absen_pkm/domain/models/absensi_model.dart';
import 'package:absen_pkm/domain/models/user_model.dart';
import 'package:absen_pkm/ui/core/theme/app_theme.dart';
import 'package:absen_pkm/ui/features/auth/view_models/auth_view_model.dart';
import 'package:absen_pkm/ui/features/presensi/view_models/presensi_view_model.dart';
import 'package:absen_pkm/ui/features/presensi/views/presensi_form_screen.dart';
import 'package:absen_pkm/ui/features/presensi/views/presensi_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../auth/auth_view_model_test.dart';
import 'presensi_view_model_test.dart';

void main() {
  testWidgets('PresensiScreen renders schedule, policy badges, and cek lokasi',
      (WidgetTester tester) async {
    final storage = FakeSecureStorageService()..token = 'tok';
    final authService = FakeAuthService()
      ..onFetchMe = () async => const UserModel(
            id: 'u1',
            name: 'Budi Santoso',
            username: 'budi.santoso',
            pegawai: PegawaiModel(
              id: 'p1',
              nama: 'Budi Santoso',
              shiftTimLabel: 'Tim A',
              jabatan: JabatanModel(id: 'j1', namaJabatan: 'Perawat'),
              unit: UnitModel(id: 'un1', namaUnit: 'Poli Umum'),
            ),
          );
    final authVm = AuthViewModel(
      authRepository: AuthRepository(
        authService: authService,
        storageService: storage,
        deviceInfoService: FakeDeviceInfoService(),
      ),
    );
    await authVm.checkSession();

    final absensiService = FakeAbsensiService();
    absensiService.onFetchStatus = () async => sampleStatus();
    absensiService.onCekLokasi = (lat, lng, acc) async =>
        const CekLokasiResultModel(
          valid: true,
          lokasi: 'Puskesmas Merdeka',
          jarak: 15,
          radius: 100,
          message: 'Lokasi terverifikasi di Puskesmas Merdeka.',
        );

    final presensiVm = PresensiViewModel(
      repository: AbsensiRepository(
        absensiService: absensiService,
        storageService: storage,
        locationService: FakeLocationService(),
        selfieService: FakeCameraSelfieService(),
      ),
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthViewModel>.value(value: authVm),
          ChangeNotifierProvider<PresensiViewModel>.value(value: presensiVm),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const PresensiScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Halo, Budi Santoso'), findsOneWidget);
    expect(find.text('Tim A'), findsOneWidget);
    expect(find.text('Wajib Selfie'), findsOneWidget);
    expect(find.text('Presensi Masuk'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('cek_lokasi_button')),
      200,
    );
    await tester.tap(find.byKey(const Key('cek_lokasi_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('cek_lokasi_result_box')), findsOneWidget);
    expect(find.textContaining('Jarak: 15 m'), findsOneWidget);
  });

  testWidgets('PresensiFormScreen (keluar) validates kegiatan_harian >= 10 chars',
      (WidgetTester tester) async {
    final storage = FakeSecureStorageService();
    final absensiService = FakeAbsensiService();
    absensiService.onFetchStatus = () async => sampleStatus();
    absensiService.onCekLokasi = (lat, lng, acc) async =>
        const CekLokasiResultModel(
          valid: true,
          lokasi: 'Puskesmas Merdeka',
          jarak: 10,
          radius: 100,
          message: 'Lokasi terverifikasi.',
        );

    final selfieService = FakeCameraSelfieService()
      ..nextFile = const SelfieFileData(
        path: '/nonexistent/selfie.jpg',
        fileName: 'selfie.jpg',
        sizeBytes: 100000,
      );

    final presensiVm = PresensiViewModel(
      repository: AbsensiRepository(
        absensiService: absensiService,
        storageService: storage,
        locationService: FakeLocationService(),
        selfieService: selfieService,
      ),
    );
    await presensiVm.loadStatus();

    await tester.pumpWidget(
      ChangeNotifierProvider<PresensiViewModel>.value(
        value: presensiVm,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const PresensiFormScreen(mode: PresensiMode.keluar),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('presensi_kegiatan_field')),
      'Pendek',
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('presensi_submit_button')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('presensi_submit_button')));
    await tester.pump();

    expect(find.text('Kegiatan harian minimal 10 karakter.'), findsOneWidget);
  });
}
