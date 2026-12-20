import 'package:dio/dio.dart';

import '../../core/errors/api_exception.dart';
import '../../domain/models/user_model.dart';
import 'api_client.dart';

/// Raw API calls for `/api/v1/auth/*` endpoints.
abstract class AuthService {
  Future<LoginResult> login({
    required String username,
    required String password,
    required String deviceName,
  });

  Future<UserModel> fetchMe();
  Future<String> logout();
  Future<String> logoutAll();
}

class DioAuthService implements AuthService {
  DioAuthService({required this._apiClient});

  final ApiClient _apiClient;

  @override
  Future<LoginResult> login({
    required String username,
    required String password,
    required String deviceName,
  }) async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: {
          'username': username,
          'password': password,
          'device_name': deviceName,
        },
      );

      final body = response.data ?? <String, dynamic>{};
      final data = body['data'];
      if (data is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Format respons login tidak valid.',
        );
      }

      final token = (data['token'] ?? '').toString();
      final userJson = data['user'];
      if (token.isEmpty || userJson is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Token atau data pengguna tidak ditemukan pada respons login.',
        );
      }

      return LoginResult(
        token: token,
        user: UserModel.fromJson(userJson),
        message: (body['message'] ?? 'Login berhasil.').toString(),
      );
    } on DioException catch (e) {
      throw ApiClient.mapDioException(e);
    }
  }

  @override
  Future<UserModel> fetchMe() async {
    try {
      final response = await _apiClient.dio.get<Map<String, dynamic>>(
        '/auth/me',
      );
      final body = response.data ?? <String, dynamic>{};
      final data = body['data'];
      if (data is! Map<String, dynamic>) {
        throw const ApiException(
          message: 'Format data profil pengguna tidak valid.',
        );
      }
      return UserModel.fromJson(data);
    } on DioException catch (e) {
      throw ApiClient.mapDioException(e);
    }
  }

  @override
  Future<String> logout() async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/auth/logout',
      );
      final body = response.data ?? <String, dynamic>{};
      return (body['message'] ?? 'Logout berhasil.').toString();
    } on DioException catch (e) {
      throw ApiClient.mapDioException(e);
    }
  }

  @override
  Future<String> logoutAll() async {
    try {
      final response = await _apiClient.dio.post<Map<String, dynamic>>(
        '/auth/logout-all',
      );
      final body = response.data ?? <String, dynamic>{};
      return (body['message'] ?? 'Berhasil logout dari seluruh perangkat.')
          .toString();
    } on DioException catch (e) {
      throw ApiClient.mapDioException(e);
    }
  }
}
