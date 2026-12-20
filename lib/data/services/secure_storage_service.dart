import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:uuid/uuid.dart';

/// Interface for secure persistence of authentication token and persistent
/// device identifier (`device_id`).
abstract class SecureStorageService {
  Future<String?> readToken();
  Future<void> writeToken(String token);
  Future<void> deleteToken();

  /// Returns a stable UUID v4 generated once on first launch.
  /// Must NOT be cleared on logout so multi-account detection works reliably.
  Future<String> getOrCreateDeviceId();
}

class FlutterSecureStorageService implements SecureStorageService {
  FlutterSecureStorageService({
    FlutterSecureStorage? storage,
    Uuid? uuid,
  })  : _storage = storage ?? const FlutterSecureStorage(),
        _uuid = uuid ?? const Uuid();

  static const String _tokenKey = 'auth_bearer_token';
  static const String _deviceIdKey = 'persistent_device_id';

  final FlutterSecureStorage _storage;
  final Uuid _uuid;

  @override
  Future<String?> readToken() => _storage.read(key: _tokenKey);

  @override
  Future<void> writeToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  @override
  Future<void> deleteToken() => _storage.delete(key: _tokenKey);

  @override
  Future<String> getOrCreateDeviceId() async {
    final existing = await _storage.read(key: _deviceIdKey);
    if (existing != null && existing.trim().isNotEmpty) {
      return existing;
    }
    final generated = _uuid.v4();
    await _storage.write(key: _deviceIdKey, value: generated);
    return generated;
  }
}
