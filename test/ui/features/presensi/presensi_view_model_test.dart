import 'dart:typed_data';

import 'package:absen_pkm/core/errors/api_exception.dart';
import 'package:absen_pkm/data/repositories/absensi_repository.dart';
import 'package:absen_pkm/data/services/absensi_service.dart';
import 'package:absen_pkm/data/services/camera_selfie_service.dart';
import 'package:absen_pkm/data/services/location_service.dart';
import 'package:absen_pkm/domain/models/absensi_model.dart';
import 'package:absen_pkm/domain/models/riwayat_rekap_model.dart';
import 'package:absen_pkm/ui/features/presensi/view_models/presensi_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../auth/auth_view_model_test.dart';

class FakeLocationService implements LocationService {
  Future<GpsPositionData> Function()? onGetPosition;

  @override
  Future<GpsPositionData> getCurrentPosition() async {
    return onGetPosition != null
        ? onGetPosition!()
        : const GpsPositionData(
            latitude: -2.9761,
            longitude: 104.7754,
            accuracy: 12.0,
          );
  }

  @override
  Future<void> openAppSettings() async {}

  @override
  Future<void> openLocationSettings() async {}
}

class FakeCameraSelfieService implements CameraSelfieService {
  SelfieFileData? nextFile;

  @override
  Future<SelfieFileData?> captureLiveSelfie() async => nextFile;
}

class FakeAbsensiService implements AbsensiService {
  Future<AbsensiStatusModel> Function()? onFetchStatus;
  Future<CekLokasiResultModel> Function(double lat, double lng, double? acc)?
      onCekLokasi;
  Future<AbsensiSubmitResultModel> Function(
    double lat,
    double lng,
    double acc,
    String deviceId,
    String? ket,
    String? fotoPath,
  )? onSubmitMasuk;
  Future<AbsensiSubmitResultModel> Function(
    double lat,
    double lng,
    double acc,
    String deviceId,
    String kegiatan,
    String? ket,
    String? fotoPath,
  )? onSubmitKeluar;
  Future<RiwayatPageModel> Function(
    String? dari,
    String? sampai,
    int page,
    int perPage,
  )? onFetchRiwayat;
  Future<RekapBulananModel> Function(String? bulan)? onFetchRekap;

  int fetchStatusCalls = 0;

  @override
  Future<AbsensiStatusModel> fetchStatus() async {
    fetchStatusCalls++;
    return onFetchStatus!();
  }

  @override
  Future<CekLokasiResultModel> cekLokasi({
    required double latitude,
    required double longitude,
    double? akurasi,
  }) async {
    return onCekLokasi!(latitude, longitude, akurasi);
  }

  @override
  Future<AbsensiSubmitResultModel> submitMasuk({
    required double latitude,
    required double longitude,
    required double accuracy,
    required String deviceId,
    String? keterangan,
    String? fotoPath,
    String? fotoFileName,
    Uint8List? fotoBytes,
  }) async {
    return onSubmitMasuk!(
      latitude,
      longitude,
      accuracy,
      deviceId,
      keterangan,
      fotoPath,
    );
  }

  @override
  Future<AbsensiSubmitResultModel> submitKeluar({
    required double latitude,
    required double longitude,
    required double accuracy,
    required String deviceId,
    required String kegiatanHarian,
    String? keterangan,
    String? fotoPath,
    String? fotoFileName,
    Uint8List? fotoBytes,
  }) async {
    return onSubmitKeluar!(
      latitude,
      longitude,
      accuracy,
      deviceId,
      kegiatanHarian,
      keterangan,
      fotoPath,
    );
  }

  @override
  Future<RiwayatPageModel> fetchRiwayat({
    String? tanggalDari,
    String? tanggalSampai,
    int page = 1,
    int perPage = 15,
  }) async {
    return onFetchRiwayat!(tanggalDari, tanggalSampai, page, perPage);
  }

  @override
  Future<RekapBulananModel> fetchRekap({String? bulan}) async {
    return onFetchRekap!(bulan);
  }
}

AbsensiStatusModel sampleStatus({AbsensiRecordModel? todayRecord}) {
  return AbsensiStatusModel(
    today: '2026-06-10',
    serverTime: '2026-06-10T07:25:00+07:00',
    absensiHariIni: todayRecord,
    jadwalHariIni: const JadwalHariIniModel(
      isWorkingDay: true,
      jamMasuk: '07:30:00',
      jamPulang: '16:00:00',
      batasTerlambat: '07:45:00',
      keterangan: 'Senin – Kamis',
    ),
    pengaturan: const PengaturanAbsensiModel(
      wajibSelfie: true,
      maksAkurasiGpsMeter: 50,
      wajibWifiKantor: false,
    ),
    lokasiTerdaftar: const [
      LokasiTerdaftarModel(
        id: 'loc-1',
        namaLokasi: 'Puskesmas Merdeka',
        latitude: -2.9761,
        longitude: 104.7754,
        radiusMeter: 100,
      ),
    ],
    riwayatTerbaru: const [],
  );
}

void main() {
  late FakeAbsensiService absensiService;
  late FakeSecureStorageService storage;
  late FakeLocationService locationService;
  late FakeCameraSelfieService selfieService;
  late PresensiViewModel vm;

  setUp(() {
    absensiService = FakeAbsensiService();
    storage = FakeSecureStorageService();
    locationService = FakeLocationService();
    selfieService = FakeCameraSelfieService();
    vm = PresensiViewModel(
      repository: AbsensiRepository(
        absensiService: absensiService,
        storageService: storage,
        locationService: locationService,
        selfieService: selfieService,
      ),
    );
  });

  group('PresensiViewModel', () {
    test('computes attendance states for null, Dinas Luar, checked-in, and Izin',
        () async {
      absensiService.onFetchStatus = () async => sampleStatus();
      await vm.loadStatus();
      expect(vm.canCheckIn, isTrue);
      expect(vm.canCheckOut, isFalse);

      absensiService.onFetchStatus = () async => sampleStatus(
            todayRecord: const AbsensiRecordModel(
              id: 'a1',
              tanggal: '2026-06-10',
              status: 'Dinas Luar',
            ),
          );
      await vm.loadStatus();
      expect(vm.isDinasLuarReadyToCheckIn, isTrue);
      expect(vm.canCheckIn, isTrue);

      absensiService.onFetchStatus = () async => sampleStatus(
            todayRecord: const AbsensiRecordModel(
              id: 'a1',
              tanggal: '2026-06-10',
              jamMasuk: '07:25',
              status: 'Hadir',
            ),
          );
      await vm.loadStatus();
      expect(vm.canCheckOut, isTrue);

      absensiService.onFetchStatus = () async => sampleStatus(
            todayRecord: const AbsensiRecordModel(
              id: 'a1',
              tanggal: '2026-06-10',
              status: 'Sakit',
            ),
          );
      await vm.loadStatus();
      expect(vm.isNonHadirToday, isTrue);
      expect(vm.canCheckIn, isFalse);
      expect(vm.canCheckOut, isFalse);
    });

    test('checkLocation detects mocked GPS location', () async {
      locationService.onGetPosition = () async {
        throw const LocationException(
          message: 'Terdeteksi Fake GPS.',
          isMocked: true,
        );
      };

      await vm.checkLocation();

      expect(vm.isMockLocationDetected, isTrue);
      expect(vm.locationError, contains('Fake GPS'));
      expect(vm.locationResult, isNull);
    });

    test('submitMasuk sends device_id and refreshes status on success',
        () async {
      String? sentDeviceId;
      absensiService.onFetchStatus = () async => sampleStatus(
            todayRecord: const AbsensiRecordModel(
              id: 'a1',
              tanggal: '2026-06-10',
              jamMasuk: '07:25',
              status: 'Hadir',
            ),
          );
      absensiService.onSubmitMasuk =
          (lat, lng, acc, deviceId, ket, fotoPath) async {
        sentDeviceId = deviceId;
        return const AbsensiSubmitResultModel(
          message: 'Presensi masuk berhasil dicatat pada pukul 07:25 WIB.',
          data: AbsensiRecordModel(
            id: 'a1',
            tanggal: '2026-06-10',
            jamMasuk: '07:25',
            status: 'Hadir',
          ),
        );
      };

      final outcome = await vm.submitMasuk(
        position: const GpsPositionData(
          latitude: -2.9761,
          longitude: 104.7754,
          accuracy: 10,
        ),
        selfie: const SelfieFileData(
          path: '/tmp/selfie.jpg',
          fileName: 'selfie.jpg',
          sizeBytes: 120000,
        ),
      );

      expect(outcome.success, isTrue);
      expect(sentDeviceId, 'device-uuid-1234');
      expect(absensiService.fetchStatusCalls, 1);
      expect(vm.canCheckOut, isTrue);
    });

    test('submitKeluar returns server 422 message cleanly on failure',
        () async {
      absensiService.onSubmitKeluar =
          (lat, lng, acc, deviceId, kegiatan, ket, fotoPath) async {
        throw const ApiException(
          statusCode: 422,
          message: 'Anda berada di luar radius Puskesmas Merdeka.',
        );
      };

      final outcome = await vm.submitKeluar(
        position: const GpsPositionData(
          latitude: -2.98,
          longitude: 104.78,
          accuracy: 15,
        ),
        kegiatanHarian: 'Pelayanan pasien poli umum dan pencatatan rekam medis.',
      );

      expect(outcome.success, isFalse);
      expect(outcome.message, contains('di luar radius'));
    });
  });
}
