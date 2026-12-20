import 'package:absen_pkm/data/repositories/pengajuan_repository.dart';
import 'package:absen_pkm/domain/models/pengajuan_model.dart';
import 'package:absen_pkm/ui/core/theme/app_theme.dart';
import 'package:absen_pkm/ui/features/pengajuan/view_models/pengajuan_view_model.dart';
import 'package:absen_pkm/ui/features/pengajuan/views/pengajuan_form_screen.dart';
import 'package:absen_pkm/ui/features/pengajuan/views/pengajuan_list_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../auth/auth_view_model_test.dart';
import 'pengajuan_view_model_test.dart';

void main() {
  testWidgets('PengajuanListScreen shows pending badge and pengajuan items',
      (WidgetTester tester) async {
    final service = FakePengajuanService();
    service.onFetchPengajuan = (status, jenis, page, perPage) async {
      return const PengajuanPageModel(
        items: [
          PengajuanModel(
            id: 'pgj-1',
            jenis: 'Sakit',
            jenisLabel: 'Sakit',
            status: 'Menunggu',
            statusLabel: 'Menunggu',
            tanggalMulai: '2026-06-15',
            tanggalSelesai: '2026-06-16',
            alasan: 'Demam tinggi',
            hasLampiran: true,
          ),
        ],
        meta: PengajuanMetaModel(
          currentPage: 1,
          lastPage: 1,
          perPage: 15,
          total: 1,
          pendingCount: 2,
          jenisOptions: PengajuanMetaModel.defaultJenisOptions,
          statusOptions: PengajuanMetaModel.defaultStatusOptions,
        ),
      );
    };

    final vm = PengajuanViewModel(
      repository: PengajuanRepository(
        pengajuanService: service,
        attachmentPicker: FakeAttachmentPickerService(),
        storageService: FakeSecureStorageService(),
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<PengajuanViewModel>.value(
        value: vm,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const PengajuanListScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2 Menunggu'), findsOneWidget);
    expect(find.text('Sakit'), findsOneWidget);
    expect(find.text('Demam tinggi'), findsOneWidget);
    expect(find.text('Memiliki lampiran'), findsOneWidget);
  });

  testWidgets('PengajuanFormScreen toggles jam_koreksi field for Koreksi Masuk',
      (WidgetTester tester) async {
    final vm = PengajuanViewModel(
      repository: PengajuanRepository(
        pengajuanService: FakePengajuanService(),
        attachmentPicker: FakeAttachmentPickerService(),
        storageService: FakeSecureStorageService(),
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<PengajuanViewModel>.value(
        value: vm,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const PengajuanFormScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Default is Izin (non-koreksi): Tanggal Selesai visible, Jam Koreksi hidden
    expect(find.byKey(const Key('pengajuan_tanggal_selesai')), findsOneWidget);
    expect(find.byKey(const Key('pengajuan_jam_koreksi')), findsNothing);

    // Switch to Koreksi Masuk
    await tester.tap(find.byKey(const Key('pengajuan_jenis_dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Koreksi Masuk').last);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('pengajuan_tanggal_selesai')), findsNothing);
    expect(find.byKey(const Key('pengajuan_jam_koreksi')), findsOneWidget);

    // Validate required alasan & jam_koreksi
    await tester.enterText(
      find.byKey(const Key('pengajuan_alasan_field')),
      'Lupa presensi masuk pagi',
    );
    await tester.scrollUntilVisible(
      find.byKey(const Key('pengajuan_submit_button')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('pengajuan_submit_button')));
    await tester.pump();

    expect(find.text('Jam koreksi wajib dipilih.'), findsOneWidget);
  });
}
