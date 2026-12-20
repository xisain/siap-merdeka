import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../core/errors/api_exception.dart';
import '../../domain/models/absensi_model.dart';
import '../../domain/models/riwayat_rekap_model.dart';
import 'api_client.dart';

/// Raw API calls for `/api/v1/absensi/*` core attendance endpoints.
abstract class AbsensiService {
  Future<AbsensiStatusModel> fetchStatus();

  Future<CekLokasiResultModel> cekLokasi({
    required double latitude,
    required double longitude,
    double? akurasi,
  });

  Future<AbsensiSubmitResultModel> submitMasuk({
    required double latitude,
    required double longitude,
    required double accuracy,
    required String deviceId,
    String? keterangan,
    String? fotoPath,
    String? fotoFileName,
    Uint8List? fotoBytes,
  });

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
  });

  Future<RiwayatPageModel> fetchRiwayat({
    String? tanggalDari,
    String? tanggalSampai,
    int page = 1,
    int perPage = 15,
  });

  Future<RekapBulananModel> fetchRekap({String? bulan});
}

class DioAbsensiService implements AbsensiService {
  DioAbsensiService({required this._apiClient});

  final ApiClient _apiClient;

  @override
  Future<AbsensiStatusModel> fetchStatus() async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/absensi/status',
      );
      final body = response.data ?? <String, dynamic>{};
      final data = body['data'];
      if (data is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Format respons status presensi tidak valid.',
        );
      }
      return AbsensiStatusModel.fromJson(data);
    } on DioException catch (e) {
      throw ApiClient.mapDioException(e);
    }
  }

  @override
  Future<CekLokasiResultModel> cekLokasi({
    required double latitude,
    required double longitude,
    double? akurasi,
  }) async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/absensi/cek-lokasi',
        data: {
          'latitude': latitude,
          'longitude': longitude,
          'akurasi': ?akurasi,
        },
        options: Options(
          validateStatus: (status) =>
              status != null && (status == 200 || status == 422),
        ),
      );
      final body = response.data ?? <String, dynamic>{};
      if (body.containsKey('valid')) {
        return CekLokasiResultModel.fromJson(body);
      }
      if (response.statusCode == 422) {
        throw ApiException(
          statusCode: 422,
          message:
              (body['message'] ?? 'Koordinat lokasi tidak valid.').toString(),
        );
      }
      return CekLokasiResultModel.fromJson(body);
    } on DioException catch (e) {
      throw ApiClient.mapDioException(e);
    }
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
    try {
      final map = <String, dynamic>{
        'latitude': latitude,
        'longitude': longitude,
        'accuracy': accuracy,
        'device_id': deviceId,
        if (keterangan != null && keterangan.trim().isNotEmpty)
          'keterangan': keterangan.trim(),
      };

      if (fotoBytes != null && fotoBytes.isNotEmpty) {
        map['foto_selfie'] = MultipartFile.fromBytes(
          fotoBytes,
          filename: fotoFileName ?? 'selfie_masuk.jpg',
        );
      } else if (!kIsWeb && fotoPath != null && fotoPath.isNotEmpty) {
        map['foto_selfie'] = await MultipartFile.fromFile(
          fotoPath,
          filename: fotoFileName ?? 'selfie_masuk.jpg',
        );
      }

      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/absensi/masuk',
        data: FormData.fromMap(map),
      );

      return _parseSubmitResponse(
        response.data,
        fallbackMessage: 'Presensi masuk berhasil dicatat.',
      );
    } on DioException catch (e) {
      throw ApiClient.mapDioException(e);
    }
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
    try {
      final map = <String, dynamic>{
        'latitude': latitude,
        'longitude': longitude,
        'accuracy': accuracy,
        'device_id': deviceId,
        'kegiatan_harian': kegiatanHarian.trim(),
        if (keterangan != null && keterangan.trim().isNotEmpty)
          'keterangan': keterangan.trim(),
      };

      if (fotoBytes != null && fotoBytes.isNotEmpty) {
        map['foto_selfie'] = MultipartFile.fromBytes(
          fotoBytes,
          filename: fotoFileName ?? 'selfie_keluar.jpg',
        );
      } else if (!kIsWeb && fotoPath != null && fotoPath.isNotEmpty) {
        map['foto_selfie'] = await MultipartFile.fromFile(
          fotoPath,
          filename: fotoFileName ?? 'selfie_keluar.jpg',
        );
      }

      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/absensi/keluar',
        data: FormData.fromMap(map),
      );

      return _parseSubmitResponse(
        response.data,
        fallbackMessage: 'Presensi keluar berhasil dicatat.',
      );
    } on DioException catch (e) {
      throw ApiClient.mapDioException(e);
    }
  }

  @override
  Future<RiwayatPageModel> fetchRiwayat({
    String? tanggalDari,
    String? tanggalSampai,
    int page = 1,
    int perPage = 15,
  }) async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/absensi/riwayat',
        queryParameters: {
          if (tanggalDari != null && tanggalDari.isNotEmpty)
            'tanggal_dari': tanggalDari,
          if (tanggalSampai != null && tanggalSampai.isNotEmpty)
            'tanggal_sampai': tanggalSampai,
          'page': page,
          'per_page': perPage,
        },
      );
      return RiwayatPageModel.fromJson(response.data ?? <String, dynamic>{});
    } on DioException catch (e) {
      throw ApiClient.mapDioException(e);
    }
  }

  @override
  Future<RekapBulananModel> fetchRekap({String? bulan}) async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/absensi/rekap',
        queryParameters: {
          if (bulan != null && bulan.isNotEmpty) 'bulan': bulan,
        },
      );
      final body = response.data ?? <String, dynamic>{};
      final data = body['data'];
      if (data is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Format respons rekap bulanan tidak valid.',
        );
      }
      return RekapBulananModel.fromJson(data);
    } on DioException catch (e) {
      throw ApiClient.mapDioException(e);
    }
  }

  AbsensiSubmitResultModel _parseSubmitResponse(
    Map<String, dynamic>? body, {
    required String fallbackMessage,
  }) {
    final safeBody = body ?? <String, dynamic>{};
    final data = safeBody['data'];
    if (data is! Map<String, dynamic>) {
      throw const ApiException(
        message: 'Format respons presensi tidak valid.',
      );
    }
    return AbsensiSubmitResultModel(
      message: (safeBody['message'] ?? fallbackMessage).toString(),
      data: AbsensiRecordModel.fromJson(data),
    );
  }
}
