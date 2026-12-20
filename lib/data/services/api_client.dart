import 'package:dio/dio.dart';

import '../../core/config/app_config.dart';
import '../../core/errors/api_exception.dart';
import 'secure_storage_service.dart';

/// Central HTTP client configured with Sanctum Bearer token authentication
/// and centralized 401 unauthorized handling.
class ApiClient {
  ApiClient({
    required this._storageService,
    Dio? dio,
    this._onUnauthorized,
  }) : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: AppConfig.apiBaseUrl,
                connectTimeout: AppConfig.connectTimeout,
                receiveTimeout: AppConfig.receiveTimeout,
                sendTimeout: AppConfig.sendTimeout,
                headers: const {
                  'Accept': 'application/json',
                },
              ),
            ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.headers['Accept'] = 'application/json';

          final isLoginRequest = options.path.endsWith('/auth/login');
          if (!isLoginRequest) {
            final token = await _storageService.readToken();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final statusCode = error.response?.statusCode;
          final isLoginRequest = error.requestOptions.path.endsWith('/auth/login');
          if (statusCode == 401 && !isLoginRequest) {
            await _storageService.deleteToken();
            _onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  final SecureStorageService _storageService;
  final Dio _dio;
  void Function()? _onUnauthorized;

  Dio get dio => _dio;

  /// Allows wiring the unauthorized callback after ViewModel creation.
  void setOnUnauthorized(void Function()? callback) {
    _onUnauthorized = callback;
  }

  /// Returns auth headers for private media endpoints (e.g. selfie & lampiran).
  Future<Map<String, String>> getAuthHeaders() async {
    final token = await _storageService.readToken();
    return {
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  /// Converts a [DioException] into a domain-friendly [ApiException].
  static ApiException mapDioException(DioException error) {
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError) {
      return const ApiException(
        message: 'Tidak dapat terhubung ke server. Periksa koneksi internet Anda.',
        isNetworkError: true,
      );
    }

    final response = error.response;
    final statusCode = response?.statusCode;
    final data = response?.data;

    String? serverMessage;
    final Map<String, List<String>> fieldErrors = {};

    if (data is Map<String, dynamic>) {
      if (data['message'] is String && (data['message'] as String).isNotEmpty) {
        serverMessage = data['message'] as String;
      }
      if (data['errors'] is Map) {
        final rawErrors = data['errors'] as Map<dynamic, dynamic>;
        rawErrors.forEach((key, value) {
          if (value is List) {
            fieldErrors[key.toString()] =
                value.map((e) => e.toString()).toList();
          } else if (value is String) {
            fieldErrors[key.toString()] = [value];
          }
        });
      }
    }

    if (statusCode == 401) {
      return ApiException(
        statusCode: 401,
        message: serverMessage ?? 'Sesi telah berakhir. Silakan login kembali.',
      );
    }

    if (statusCode == 403) {
      return ApiException(
        statusCode: 403,
        message: serverMessage ?? 'Anda tidak memiliki akses untuk tindakan ini.',
      );
    }

    if (statusCode == 404) {
      return ApiException(
        statusCode: 404,
        message: serverMessage ?? 'Data tidak ditemukan.',
      );
    }

    if (statusCode == 429) {
      return const ApiException(
        statusCode: 429,
        message:
            'Terlalu banyak percobaan. Mohon tunggu 1 menit sebelum mencoba lagi.',
      );
    }

    if (statusCode == 422) {
      final firstFieldMsg = fieldErrors.values
          .expand((list) => list)
          .cast<String?>()
          .firstWhere((e) => e != null && e.isNotEmpty, orElse: () => null);
      return ApiException(
        statusCode: 422,
        message: firstFieldMsg ?? serverMessage ?? 'Data yang dikirim tidak valid.',
        fieldErrors: fieldErrors,
      );
    }

    return ApiException(
      statusCode: statusCode,
      message: serverMessage ?? 'Terjadi kesalahan pada server. Silakan coba lagi.',
      fieldErrors: fieldErrors,
      isNetworkError: statusCode == null,
    );
  }
}
