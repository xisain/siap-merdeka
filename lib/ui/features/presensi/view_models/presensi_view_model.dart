import 'package:flutter/foundation.dart';

import '../../../../core/errors/api_exception.dart';
import '../../../../data/repositories/absensi_repository.dart';
import '../../../../data/services/camera_selfie_service.dart';
import '../../../../data/services/location_service.dart';
import '../../../../domain/models/absensi_model.dart';

class PresensiActionOutcome {
  const PresensiActionOutcome({
    required this.success,
    required this.message,
  });

  final bool success;
  final String message;
}

class PresensiViewModel extends ChangeNotifier {
  PresensiViewModel({required this._repository});

  final AbsensiRepository _repository;

  AbsensiStatusModel? _status;
  AbsensiStatusModel? get status => _status;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool _isCheckingLocation = false;
  bool get isCheckingLocation => _isCheckingLocation;

  GpsPositionData? _lastPosition;
  GpsPositionData? get lastPosition => _lastPosition;

  CekLokasiResultModel? _locationResult;
  CekLokasiResultModel? get locationResult => _locationResult;

  String? _locationError;
  String? get locationError => _locationError;

  bool _isLocationServiceDisabled = false;
  bool get isLocationServiceDisabled => _isLocationServiceDisabled;

  bool _isPermissionDeniedForever = false;
  bool get isPermissionDeniedForever => _isPermissionDeniedForever;

  bool _isMockLocationDetected = false;
  bool get isMockLocationDetected => _isMockLocationDetected;

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  AbsensiRecordModel? get todayRecord => _status?.absensiHariIni;

  bool get isNonHadirToday => todayRecord?.isNonHadir ?? false;

  bool get isDinasLuarReadyToCheckIn =>
      todayRecord != null &&
      todayRecord!.isDinasLuar &&
      todayRecord!.jamMasuk == null;

  bool get canCheckIn => todayRecord == null || isDinasLuarReadyToCheckIn;

  bool get canCheckOut =>
      todayRecord != null &&
      !todayRecord!.isNonHadir &&
      todayRecord!.jamMasuk != null &&
      todayRecord!.jamKeluar == null;

  bool get isCompletedToday =>
      todayRecord != null &&
      todayRecord!.jamMasuk != null &&
      todayRecord!.jamKeluar != null;

  bool get wajibSelfie => _status?.pengaturan.wajibSelfie ?? false;

  Future<void> loadStatus() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _status = await _repository.fetchStatus();
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat status presensi. Silakan coba lagi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> checkLocation() async {
    _isCheckingLocation = true;
    _locationError = null;
    _isLocationServiceDisabled = false;
    _isPermissionDeniedForever = false;
    _isMockLocationDetected = false;
    notifyListeners();

    try {
      final bundle = await _repository.checkCurrentLocation();
      _lastPosition = bundle.position;
      _locationResult = bundle.result;
    } on LocationException catch (e) {
      _locationError = e.message;
      _isLocationServiceDisabled = e.isServiceDisabled;
      _isPermissionDeniedForever = e.isPermissionDeniedForever;
      _isMockLocationDetected = e.isMocked;
      _locationResult = null;
    } on ApiException catch (e) {
      _locationError = e.message;
      _locationResult = null;
    } catch (_) {
      _locationError = 'Gagal membaca koordinat GPS. Silakan coba lagi.';
      _locationResult = null;
    } finally {
      _isCheckingLocation = false;
      notifyListeners();
    }
  }

  Future<void> openLocationSettings() => _repository.openLocationSettings();

  Future<void> openAppSettings() => _repository.openAppSettings();

  Future<SelfieFileData?> captureSelfie() => _repository.captureLiveSelfie();

  Future<PresensiActionOutcome> submitMasuk({
    required GpsPositionData position,
    String? keterangan,
    SelfieFileData? selfie,
  }) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final result = await _repository.submitMasuk(
        position: position,
        keterangan: keterangan,
        selfie: selfie,
      );
      await loadStatus();
      return PresensiActionOutcome(success: true, message: result.message);
    } on ApiException catch (e) {
      return PresensiActionOutcome(success: false, message: e.message);
    } catch (_) {
      return const PresensiActionOutcome(
        success: false,
        message: 'Gagal mengirim presensi masuk. Silakan coba lagi.',
      );
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<PresensiActionOutcome> submitKeluar({
    required GpsPositionData position,
    required String kegiatanHarian,
    String? keterangan,
    SelfieFileData? selfie,
  }) async {
    _isSubmitting = true;
    notifyListeners();

    try {
      final result = await _repository.submitKeluar(
        position: position,
        kegiatanHarian: kegiatanHarian,
        keterangan: keterangan,
        selfie: selfie,
      );
      await loadStatus();
      return PresensiActionOutcome(success: true, message: result.message);
    } on ApiException catch (e) {
      return PresensiActionOutcome(success: false, message: e.message);
    } catch (_) {
      return const PresensiActionOutcome(
        success: false,
        message: 'Gagal mengirim presensi keluar. Silakan coba lagi.',
      );
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  void clear() {
    _status = null;
    _errorMessage = null;
    _lastPosition = null;
    _locationResult = null;
    _locationError = null;
    _isLocationServiceDisabled = false;
    _isPermissionDeniedForever = false;
    _isMockLocationDetected = false;
    notifyListeners();
  }
}
