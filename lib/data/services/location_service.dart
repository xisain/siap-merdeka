import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

class GpsPositionData {
  const GpsPositionData({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    this.isMocked = false,
  });

  final double latitude;
  final double longitude;
  final double accuracy;
  final bool isMocked;
}

class LocationException implements Exception {
  const LocationException({
    required this.message,
    this.isServiceDisabled = false,
    this.isPermissionDeniedForever = false,
    this.isMocked = false,
  });

  final String message;
  final bool isServiceDisabled;
  final bool isPermissionDeniedForever;
  final bool isMocked;

  @override
  String toString() => 'LocationException($message)';
}

abstract class LocationService {
  Future<GpsPositionData> getCurrentPosition();
  Future<void> openLocationSettings();
  Future<void> openAppSettings();
}

class GeolocatorLocationService implements LocationService {
  const GeolocatorLocationService();

  @override
  Future<GpsPositionData> getCurrentPosition() async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw const LocationException(
        message:
            'Layanan GPS tidak aktif. Aktifkan lokasi/GPS di pengaturan perangkat Anda.',
        isServiceDisabled: true,
      );
    }

    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw const LocationException(
          message:
              'Izin lokasi ditolak. Aplikasi membutuhkan akses GPS untuk presensi.',
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        message:
            'Izin lokasi ditolak permanen. Buka Pengaturan Aplikasi untuk mengaktifkan izin lokasi.',
        isPermissionDeniedForever: true,
      );
    }

    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );

    if (position.isMocked) {
      throw const LocationException(
        message:
            'Terdeteksi Fake GPS / lokasi palsu pada perangkat Anda. Nonaktifkan aplikasi mock location sebelum melakukan presensi.',
        isMocked: true,
      );
    }

    if (position.accuracy <= 0) {
      throw const LocationException(
        message:
            'Akurasi GPS belum terbaca dengan baik. Coba berpindah ke area terbuka lalu muat ulang lokasi.',
      );
    }

    return GpsPositionData(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: position.accuracy,
      isMocked: position.isMocked,
    );
  }

  @override
  Future<void> openLocationSettings() async {
    if (kIsWeb) return;
    await Geolocator.openLocationSettings();
  }

  @override
  Future<void> openAppSettings() async {
    if (kIsWeb) return;
    await Geolocator.openAppSettings();
  }
}
