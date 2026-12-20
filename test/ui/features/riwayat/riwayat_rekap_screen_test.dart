import 'package:absen_pkm/data/repositories/absensi_repository.dart';
import 'package:absen_pkm/domain/models/absensi_model.dart';
import 'package:absen_pkm/domain/models/riwayat_rekap_model.dart';
import 'package:absen_pkm/ui/core/theme/app_theme.dart';
import 'package:absen_pkm/ui/features/riwayat/view_models/riwayat_view_model.dart';
import 'package:absen_pkm/ui/features/riwayat/views/riwayat_rekap_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../auth/auth_view_model_test.dart';
import '../presensi/presensi_view_model_test.dart';

void main() {
  testWidgets('RiwayatRekapScreen renders Riwayat list and Rekap Bulanan tab',
      (WidgetTester tester) async {
    final storage = FakeSecureStorageService()..token = 'tok';
    final absensiService = FakeAbsensiService();
    absensiService.onFetchRiwayat = (dari, sampai, page, perPage) async {
      return const RiwayatPageModel(
        items: [
          AbsensiRecordModel(
            id: 'abs-1',
            tanggal: '2026-06-10',
            jamMasuk: '07:25',
            jamKeluar: '16:05',
            durasi: '8j 40m',
            status: 'Hadir',
            kegiatanHarian: 'Pelayanan poli umum',
            lokasiMasuk: 'Puskesmas Merdeka',
            fotoMasukUrl: 'https://example.com/foto/masuk',
          ),
        ],
        meta: PaginationMetaModel(
          currentPage: 1,
          lastPage: 1,
          perPage: 15,
          total: 1,
        ),
      );
    };
    absensiService.onFetchRekap = (bulan) async {
      return const RekapBulananModel(
        bulan: '2026-06',
        periodeLabel: 'Juni 2026',
        summary: RekapSummaryModel(
          hadir: 18,
          lengkap: 17,
          terlambat: 1,
          pulangCepat: 0,
          belumPulang: 1,
          tidakHadir: 0,
          izin: 1,
          sakit: 0,
          cuti: 0,
          dinasLuar: 1,
          kinerjaTerisi: 17,
        ),
        days: [
          RekapDayModel(
            day: 1,
            date: '2026-06-01',
            dateLabel: '01 Jun 2026',
            dayName: 'Senin',
            isWorkingDay: true,
            isSunday: false,
            isSaturday: false,
            isFuture: false,
            scheduleLabel: '07:30 – 16:00',
            masuk: '07:25',
            keluar: '16:05',
            durasi: '8j 40m',
            statusLabel: 'Hadir',
            statusTone: 'emerald',
            hasRecord: true,
          ),
        ],
      );
    };

    final vm = RiwayatViewModel(
      repository: AbsensiRepository(
        absensiService: absensiService,
        storageService: storage,
        locationService: FakeLocationService(),
        selfieService: FakeCameraSelfieService(),
      ),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<RiwayatViewModel>.value(
        value: vm,
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const RiwayatRekapScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('2026-06-10'), findsOneWidget);
    expect(find.text('Pelayanan poli umum'), findsOneWidget);
    expect(find.text('Foto Masuk'), findsOneWidget);

    await tester.tap(find.byKey(const Key('tab_rekap')));
    await tester.pumpAndSettle();

    expect(find.text('Juni 2026'), findsOneWidget);
    expect(find.text('Ringkasan Bulanan'), findsOneWidget);
    expect(find.text('Senin, 01 Jun 2026'), findsOneWidget);
  });
}
