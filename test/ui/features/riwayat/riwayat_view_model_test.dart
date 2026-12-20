import 'package:absen_pkm/data/repositories/absensi_repository.dart';
import 'package:absen_pkm/domain/models/absensi_model.dart';
import 'package:absen_pkm/domain/models/riwayat_rekap_model.dart';
import 'package:absen_pkm/ui/features/riwayat/view_models/riwayat_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_view_model_test.dart';
import '../presensi/presensi_view_model_test.dart';

void main() {
  late FakeAbsensiService absensiService;
  late FakeSecureStorageService storage;
  late RiwayatViewModel vm;

  setUp(() {
    absensiService = FakeAbsensiService();
    storage = FakeSecureStorageService()..token = 'secret-bearer';
    vm = RiwayatViewModel(
      repository: AbsensiRepository(
        absensiService: absensiService,
        storageService: storage,
        locationService: FakeLocationService(),
        selfieService: FakeCameraSelfieService(),
      ),
    );
  });

  group('RiwayatViewModel', () {
    test('loads paginated riwayat and appends next page', () async {
      absensiService.onFetchRiwayat = (dari, sampai, page, perPage) async {
        if (page == 1) {
          return const RiwayatPageModel(
            items: [
              AbsensiRecordModel(
                id: 'a1',
                tanggal: '2026-06-10',
                jamMasuk: '07:25',
                status: 'Hadir',
              ),
            ],
            meta: PaginationMetaModel(
              currentPage: 1,
              lastPage: 2,
              perPage: 1,
              total: 2,
            ),
          );
        }
        return const RiwayatPageModel(
          items: [
            AbsensiRecordModel(
              id: 'a2',
              tanggal: '2026-06-09',
              jamMasuk: '07:20',
              status: 'Hadir',
            ),
          ],
          meta: PaginationMetaModel(
            currentPage: 2,
            lastPage: 2,
            perPage: 1,
            total: 2,
          ),
        );
      };

      await vm.loadRiwayat();
      expect(vm.items.length, 1);
      expect(vm.hasMore, isTrue);

      await vm.loadMoreRiwayat();
      expect(vm.items.length, 2);
      expect(vm.hasMore, isFalse);
    });

    test('applies and clears date range filter', () async {
      String? lastDari;
      String? lastSampai;
      absensiService.onFetchRiwayat = (dari, sampai, page, perPage) async {
        lastDari = dari;
        lastSampai = sampai;
        return const RiwayatPageModel(
          items: [],
          meta: PaginationMetaModel(
            currentPage: 1,
            lastPage: 1,
            perPage: 15,
            total: 0,
          ),
        );
      };

      await vm.setDateFilter(
        tanggalDari: '2026-06-01',
        tanggalSampai: '2026-06-10',
      );
      expect(vm.hasDateFilter, isTrue);
      expect(lastDari, '2026-06-01');
      expect(lastSampai, '2026-06-10');

      await vm.clearDateFilter();
      expect(vm.hasDateFilter, isFalse);
      expect(lastDari, isNull);
    });

    test('loads monthly rekap and navigates months', () async {
      String? requestedBulan;
      absensiService.onFetchRekap = (bulan) async {
        requestedBulan = bulan;
        return RekapBulananModel(
          bulan: bulan ?? '2026-06',
          periodeLabel: 'Periode $bulan',
          summary: const RekapSummaryModel(
            hadir: 10,
            lengkap: 10,
            terlambat: 0,
            pulangCepat: 0,
            belumPulang: 0,
            tidakHadir: 0,
            izin: 0,
            sakit: 0,
            cuti: 0,
            dinasLuar: 0,
            kinerjaTerisi: 10,
          ),
          days: const [],
        );
      };

      await vm.loadRekap(month: DateTime(2026, 6));
      expect(requestedBulan, '2026-06');

      await vm.previousMonth();
      expect(requestedBulan, '2026-05');

      await vm.nextMonth();
      expect(requestedBulan, '2026-06');
    });

    test('exposes Bearer Authorization header for private selfie preview',
        () async {
      final headers = await vm.getAuthHeaders();
      expect(headers['Authorization'], 'Bearer secret-bearer');
    });
  });
}
