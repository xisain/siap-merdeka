import '../../domain/models/absensi_model.dart';
import '../../domain/models/riwayat_rekap_model.dart';
import '../services/absensi_service.dart';
import '../services/camera_selfie_service.dart';
import '../services/location_service.dart';
import '../services/secure_storage_service.dart';

class LocationCheckBundle {
  const LocationCheckBundle({
    required this.position,
    required this.result,
  });

  final GpsPositionData position;
  final CekLokasiResultModel result;
}

class AbsensiRepository {
  AbsensiRepository({
    required this._absensiService,
    required this._storageService,
    required this._locationService,
    required this._selfieService,
  });

  final AbsensiService _absensiService;
  final SecureStorageService _storageService;
  final LocationService _locationService;
  final CameraSelfieService _selfieService;

  Future<AbsensiStatusModel> fetchStatus() => _absensiService.fetchStatus();

  Future<GpsPositionData> getCurrentPosition() =>
      _locationService.getCurrentPosition();

  Future<void> openLocationSettings() =>
      _locationService.openLocationSettings();

  Future<void> openAppSettings() => _locationService.openAppSettings();

  Future<SelfieFileData?> captureLiveSelfie() =>
      _selfieService.captureLiveSelfie();

  Future<LocationCheckBundle> checkCurrentLocation() async {
    final position = await _locationService.getCurrentPosition();
    final result = await _absensiService.cekLokasi(
      latitude: position.latitude,
      longitude: position.longitude,
      akurasi: position.accuracy,
    );
    return LocationCheckBundle(position: position, result: result);
  }

  Future<AbsensiSubmitResultModel> submitMasuk({
    required GpsPositionData position,
    String? keterangan,
    SelfieFileData? selfie,
  }) async {
    final deviceId = await _storageService.getOrCreateDeviceId();
    return _absensiService.submitMasuk(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: position.accuracy,
      deviceId: deviceId,
      keterangan: keterangan,
      fotoPath: selfie?.path,
      fotoFileName: selfie?.fileName,
      fotoBytes: selfie?.bytes,
    );
  }

  Future<AbsensiSubmitResultModel> submitKeluar({
    required GpsPositionData position,
    required String kegiatanHarian,
    String? keterangan,
    SelfieFileData? selfie,
  }) async {
    final deviceId = await _storageService.getOrCreateDeviceId();
    return _absensiService.submitKeluar(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: position.accuracy,
      deviceId: deviceId,
      kegiatanHarian: kegiatanHarian,
      keterangan: keterangan,
      fotoPath: selfie?.path,
      fotoFileName: selfie?.fileName,
      fotoBytes: selfie?.bytes,
    );
  }

  Future<RiwayatPageModel> fetchRiwayat({
    String? tanggalDari,
    String? tanggalSampai,
    int page = 1,
    int perPage = 15,
  }) =>
      _absensiService.fetchRiwayat(
        tanggalDari: tanggalDari,
        tanggalSampai: tanggalSampai,
        page: page,
        perPage: perPage,
      );

  Future<RekapBulananModel> fetchRekap({String? bulan}) =>
      _absensiService.fetchRekap(bulan: bulan);

  Future<Map<String, String>> getAuthHeaders() async {
    final token = await _storageService.readToken();
    return {
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }
}
