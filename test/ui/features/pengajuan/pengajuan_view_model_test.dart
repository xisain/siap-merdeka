import 'dart:typed_data';

import 'package:absen_pkm/data/repositories/pengajuan_repository.dart';
import 'package:absen_pkm/data/services/attachment_picker_service.dart';
import 'package:absen_pkm/data/services/pengajuan_service.dart';
import 'package:absen_pkm/domain/models/pengajuan_model.dart';
import 'package:absen_pkm/ui/features/pengajuan/view_models/pengajuan_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_view_model_test.dart';

class FakeAttachmentPickerService implements AttachmentPickerService {
  AttachmentFileData? nextFile;

  @override
  Future<AttachmentFileData?> pickAttachment() async => nextFile;
}

class FakePengajuanService implements PengajuanService {
  Future<PengajuanPageModel> Function(
    String? status,
    String? jenis,
    int page,
    int perPage,
  )? onFetchPengajuan;
  Future<PengajuanModel> Function(String id)? onFetchDetail;
  Future<PengajuanCreateResultModel> Function(
    String jenis,
    String mulai,
    String selesai,
    String? jamKoreksi,
    String alasan,
    String? lampiranPath,
  )? onCreate;
  Future<DownloadedAttachment> Function(String url, String id)? onDownload;

  @override
  Future<PengajuanPageModel> fetchPengajuan({
    String? status,
    String? jenis,
    int page = 1,
    int perPage = 15,
  }) async {
    return onFetchPengajuan!(status, jenis, page, perPage);
  }

  @override
  Future<PengajuanModel> fetchDetail(String id) async => onFetchDetail!(id);

  @override
  Future<PengajuanCreateResultModel> createPengajuan({
    required String jenis,
    required String tanggalMulai,
    required String tanggalSelesai,
    String? jamKoreksi,
    required String alasan,
    String? lampiranPath,
    String? lampiranFileName,
    Uint8List? lampiranBytes,
  }) async {
    return onCreate!(
      jenis,
      tanggalMulai,
      tanggalSelesai,
      jamKoreksi,
      alasan,
      lampiranPath,
    );
  }

  @override
  Future<DownloadedAttachment> downloadLampiran({
    required String url,
    required String pengajuanId,
  }) async {
    return onDownload!(url, pengajuanId);
  }
}

void main() {
  late FakePengajuanService service;
  late FakeAttachmentPickerService picker;
  late PengajuanViewModel vm;

  setUp(() {
    service = FakePengajuanService();
    picker = FakeAttachmentPickerService();
    vm = PengajuanViewModel(
      repository: PengajuanRepository(
        pengajuanService: service,
        attachmentPicker: picker,
        storageService: FakeSecureStorageService(),
      ),
    );
  });

  group('PengajuanViewModel', () {
    test('loads pengajuan, applies status/jenis filters, and tracks pendingCount',
        () async {
      String? lastStatus;
      String? lastJenis;

      service.onFetchPengajuan = (status, jenis, page, perPage) async {
        lastStatus = status;
        lastJenis = jenis;
        return const PengajuanPageModel(
          items: [
            PengajuanModel(
              id: 'pgj-1',
              jenis: 'Izin',
              jenisLabel: 'Izin',
              status: 'Menunggu',
              statusLabel: 'Menunggu',
              tanggalMulai: '2026-06-15',
              tanggalSelesai: '2026-06-16',
              alasan: 'Urusan keluarga',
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

      await vm.loadPengajuan();
      expect(vm.items.length, 1);
      expect(vm.pendingCount, 2);

      await vm.setStatusFilter('Menunggu');
      await vm.setJenisFilter('Izin');
      expect(lastStatus, 'Menunggu');
      expect(lastJenis, 'Izin');
      expect(vm.hasActiveFilters, isTrue);

      await vm.clearFilters();
      expect(vm.hasActiveFilters, isFalse);
      expect(lastStatus, isNull);
    });

    test('createPengajuan submits koreksi with HH:mm and refreshes list',
        () async {
      String? sentJam;
      int listFetchCount = 0;

      service.onFetchPengajuan = (status, jenis, page, perPage) async {
        listFetchCount++;
        return const PengajuanPageModel(
          items: [],
          meta: PengajuanMetaModel(
            currentPage: 1,
            lastPage: 1,
            perPage: 15,
            total: 0,
            pendingCount: 1,
            jenisOptions: PengajuanMetaModel.defaultJenisOptions,
            statusOptions: PengajuanMetaModel.defaultStatusOptions,
          ),
        );
      };

      service.onCreate =
          (jenis, mulai, selesai, jamKoreksi, alasan, lampiranPath) async {
        sentJam = jamKoreksi;
        return const PengajuanCreateResultModel(
          message: 'Pengajuan berhasil dikirim.',
          data: PengajuanModel(
            id: 'pgj-2',
            jenis: 'Koreksi Masuk',
            jenisLabel: 'Koreksi Masuk',
            status: 'Menunggu',
            statusLabel: 'Menunggu',
            tanggalMulai: '2026-06-15',
            tanggalSelesai: '2026-06-15',
            jamKoreksi: '07:30',
            alasan: 'Lupa absen masuk',
          ),
        );
      };

      final outcome = await vm.createPengajuan(
        jenis: 'Koreksi Masuk',
        tanggalMulai: '2026-06-15',
        tanggalSelesai: '2026-06-15',
        jamKoreksi: '07:30',
        alasan: 'Lupa absen masuk',
      );

      expect(outcome.success, isTrue);
      expect(sentJam, '07:30');
      expect(listFetchCount, 1);
    });
  });
}
