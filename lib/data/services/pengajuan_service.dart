import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/errors/api_exception.dart';
import '../../domain/models/pengajuan_model.dart';
import 'api_client.dart';

abstract class PengajuanService {
  Future<PengajuanPageModel> fetchPengajuan({
    String? status,
    String? jenis,
    int page = 1,
    int perPage = 15,
  });

  Future<PengajuanModel> fetchDetail(String id);

  Future<PengajuanCreateResultModel> createPengajuan({
    required String jenis,
    required String tanggalMulai,
    required String tanggalSelesai,
    String? jamKoreksi,
    required String alasan,
    String? lampiranPath,
    String? lampiranFileName,
    Uint8List? lampiranBytes,
  });

  Future<DownloadedAttachment> downloadLampiran({
    required String url,
    required String pengajuanId,
  });
}

class DioPengajuanService implements PengajuanService {
  DioPengajuanService({required this._apiClient});

  final ApiClient _apiClient;

  @override
  Future<PengajuanPageModel> fetchPengajuan({
    String? status,
    String? jenis,
    int page = 1,
    int perPage = 15,
  }) async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/absensi/pengajuan',
        queryParameters: {
          if (status != null && status.isNotEmpty) 'status': status,
          if (jenis != null && jenis.isNotEmpty) 'jenis': jenis,
          'page': page,
          'per_page': perPage,
        },
      );
      return PengajuanPageModel.fromJson(response.data ?? <String, dynamic>{});
    } on DioException catch (e) {
      throw ApiClient.mapDioException(e);
    }
  }

  @override
  Future<PengajuanModel> fetchDetail(String id) async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/absensi/pengajuan/$id',
      );
      final body = response.data ?? <String, dynamic>{};
      final data = body['data'];
      if (data is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Format detail pengajuan tidak valid.',
        );
      }
      return PengajuanModel.fromJson(data);
    } on DioException catch (e) {
      throw ApiClient.mapDioException(e);
    }
  }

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
    try {
      final map = <String, dynamic>{
        'jenis': jenis,
        'tanggal_mulai': tanggalMulai,
        'tanggal_selesai': tanggalSelesai,
        if (jamKoreksi != null && jamKoreksi.trim().isNotEmpty)
          'jam_koreksi': jamKoreksi.trim(),
        'alasan': alasan.trim(),
      };

      if (lampiranBytes != null && lampiranBytes.isNotEmpty) {
        map['lampiran'] = MultipartFile.fromBytes(
          lampiranBytes,
          filename: lampiranFileName ?? 'lampiran',
        );
      } else if (!kIsWeb && lampiranPath != null && lampiranPath.isNotEmpty) {
        map['lampiran'] = await MultipartFile.fromFile(
          lampiranPath,
          filename: lampiranFileName ?? 'lampiran',
        );
      }

      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/absensi/pengajuan',
        data: FormData.fromMap(map),
      );
      final body = response.data ?? <String, dynamic>{};
      final data = body['data'];
      if (data is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Format respons pengajuan tidak valid.',
        );
      }
      return PengajuanCreateResultModel(
        message: (body['message'] ??
                'Pengajuan absensi berhasil dikirim dan menunggu persetujuan.')
            .toString(),
        data: PengajuanModel.fromJson(data),
      );
    } on DioException catch (e) {
      throw ApiClient.mapDioException(e);
    }
  }

  @override
  Future<DownloadedAttachment> downloadLampiran({
    required String url,
    required String pengajuanId,
  }) async {
    try {
      final response = await _apiClient.dio.get<List<int>>(
        url,
        options: Options(
          responseType: ResponseType.bytes,
          headers: const {'Accept': '*/*'},
        ),
      );

      final bytes = response.data;
      if (bytes == null || bytes.isEmpty) {
        throw const ApiException(
          message: 'File lampiran kosong atau tidak dapat diunduh.',
        );
      }

      final contentType =
          response.headers.value(Headers.contentTypeHeader) ?? 'application/octet-stream';
      final ext = _extensionFromContentType(contentType);
      final fileName = 'lampiran_$pengajuanId.$ext';

      if (kIsWeb) {
        return DownloadedAttachment(
          filePath: '',
          contentType: contentType,
          bytes: Uint8List.fromList(bytes),
          fileName: fileName,
        );
      }

      final dir = await getTemporaryDirectory();
      final filePath = '${dir.path}${Platform.pathSeparator}$fileName';
      final file = File(filePath);
      await file.writeAsBytes(bytes, flush: true);

      return DownloadedAttachment(
        filePath: filePath,
        contentType: contentType,
        fileName: fileName,
      );
    } on DioException catch (e) {
      throw ApiClient.mapDioException(e);
    }
  }

  String _extensionFromContentType(String contentType) {
    final lower = contentType.toLowerCase();
    if (lower.contains('pdf')) return 'pdf';
    if (lower.contains('png')) return 'png';
    if (lower.contains('webp')) return 'webp';
    if (lower.contains('jpeg') || lower.contains('jpg')) return 'jpg';
    return 'bin';
  }
}
