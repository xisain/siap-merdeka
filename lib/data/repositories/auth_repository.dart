import '../../core/errors/api_exception.dart';
import '../../domain/models/user_model.dart';
import '../services/auth_service.dart';
import '../services/device_info_service.dart';
import '../services/secure_storage_service.dart';

/// Single source of truth for authentication session, token storage, and
/// persistent `device_id` initialization.
class AuthRepository {
  AuthRepository({
    required this._authService,
    required this._storageService,
    required this._deviceInfoService,
  });

  final AuthService _authService;
  final SecureStorageService _storageService;
  final DeviceInfoService _deviceInfoService;

  Future<bool> hasStoredToken() async {
    final token = await _storageService.readToken();
    return token != null && token.trim().isNotEmpty;
  }

  Future<String> ensureDeviceId() => _storageService.getOrCreateDeviceId();

  Future<UserModel?> restoreSession() async {
    await ensureDeviceId();

    final hasToken = await hasStoredToken();
    if (!hasToken) {
      return null;
    }

    try {
      return await _authService.fetchMe();
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await _storageService.deleteToken();
        return null;
      }
      // Preserve token on network/timeout errors so the user can retry.
      rethrow;
    }
  }

  Future<UserModel> login({
    required String username,
    required String password,
  }) async {
    final deviceName = await _deviceInfoService.getDeviceName();
    final result = await _authService.login(
      username: username.trim(),
      password: password,
      deviceName: deviceName,
    );

    await _storageService.writeToken(result.token);
    await ensureDeviceId();
    return result.user;
  }

  Future<UserModel> refreshProfile() => _authService.fetchMe();

  Future<String> logout() async {
    try {
      return await _authService.logout();
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        return 'Sesi berakhir.';
      }
      rethrow;
    } finally {
      await _storageService.deleteToken();
    }
  }

  Future<String> logoutAll() async {
    try {
      return await _authService.logoutAll();
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        return 'Sesi berakhir.';
      }
      rethrow;
    } finally {
      await _storageService.deleteToken();
    }
  }

  Future<void> clearLocalSession() => _storageService.deleteToken();
}
