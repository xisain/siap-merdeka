import 'package:absen_pkm/core/errors/api_exception.dart';
import 'package:absen_pkm/data/repositories/auth_repository.dart';
import 'package:absen_pkm/data/services/auth_service.dart';
import 'package:absen_pkm/data/services/device_info_service.dart';
import 'package:absen_pkm/data/services/secure_storage_service.dart';
import 'package:absen_pkm/domain/models/user_model.dart';
import 'package:absen_pkm/ui/features/auth/view_models/auth_view_model.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeSecureStorageService implements SecureStorageService {
  String? token;
  String? deviceId;

  @override
  Future<void> deleteToken() async {
    token = null;
  }

  @override
  Future<String> getOrCreateDeviceId() async {
    deviceId ??= 'device-uuid-1234';
    return deviceId!;
  }

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> writeToken(String value) async {
    token = value;
  }
}

class FakeDeviceInfoService implements DeviceInfoService {
  @override
  Future<String> getDeviceName() async => 'Samsung SM-A546E';
}

class FakeAuthService implements AuthService {
  Future<LoginResult> Function(String username, String password, String device)?
      onLogin;
  Future<UserModel> Function()? onFetchMe;
  Future<String> Function()? onLogout;
  Future<String> Function()? onLogoutAll;

  int logoutCalls = 0;
  int logoutAllCalls = 0;

  @override
  Future<LoginResult> login({
    required String username,
    required String password,
    required String deviceName,
  }) async {
    return onLogin!(username, password, deviceName);
  }

  @override
  Future<UserModel> fetchMe() async => onFetchMe!();

  @override
  Future<String> logout() async {
    logoutCalls++;
    return onLogout != null ? onLogout!() : 'Logout berhasil.';
  }

  @override
  Future<String> logoutAll() async {
    logoutAllCalls++;
    return onLogoutAll != null
        ? onLogoutAll!()
        : 'Berhasil logout dari seluruh perangkat.';
  }
}

UserModel _sampleUser() {
  return const UserModel(
    id: 'u1',
    name: 'Budi Santoso',
    username: 'budi.santoso',
    email: 'budi@pkm-merdeka.go.id',
    role: RoleModel(id: 'r1', nama: 'Pegawai', slug: 'pegawai'),
    pegawai: PegawaiModel(
      id: 'p1',
      nama: 'Budi Santoso',
      nip: '199001012020011001',
      shiftTim: 'A',
      shiftTimLabel: 'Tim A',
      jabatan: JabatanModel(id: 'j1', namaJabatan: 'Perawat'),
      unit: UnitModel(id: 'un1', namaUnit: 'Poli Umum'),
    ),
  );
}

void main() {
  late FakeSecureStorageService storage;
  late FakeAuthService authService;
  late AuthRepository repository;
  late AuthViewModel viewModel;

  setUp(() {
    storage = FakeSecureStorageService();
    authService = FakeAuthService();
    repository = AuthRepository(
      authService: authService,
      storageService: storage,
      deviceInfoService: FakeDeviceInfoService(),
    );
    viewModel = AuthViewModel(authRepository: repository);
  });

  group('AuthViewModel', () {
    test('checkSession transitions to unauthenticated when no token stored',
        () async {
      await viewModel.checkSession();

      expect(viewModel.status, AuthStatus.unauthenticated);
      expect(viewModel.user, isNull);
      expect(storage.deviceId, isNotNull);
    });

    test('checkSession restores authenticated user when token is valid',
        () async {
      storage.token = 'valid-token';
      authService.onFetchMe = () async => _sampleUser();

      await viewModel.checkSession();

      expect(viewModel.status, AuthStatus.authenticated);
      expect(viewModel.user?.username, 'budi.santoso');
    });

    test('checkSession clears token and unauthenticates on 401', () async {
      storage.token = 'expired-token';
      authService.onFetchMe = () async {
        throw const ApiException(
          statusCode: 401,
          message: 'Unauthenticated.',
        );
      };

      await viewModel.checkSession();

      expect(viewModel.status, AuthStatus.unauthenticated);
      expect(storage.token, isNull);
    });

    test('checkSession keeps token on network error so user can retry',
        () async {
      storage.token = 'still-valid-token';
      authService.onFetchMe = () async {
        throw const ApiException(
          message: 'Tidak dapat terhubung ke server.',
          isNetworkError: true,
        );
      };

      await viewModel.checkSession();

      expect(viewModel.status, AuthStatus.networkError);
      expect(storage.token, 'still-valid-token');
      expect(viewModel.errorMessage, isNotNull);
    });

    test('login trims username, stores token, and preserves device_id',
        () async {
      String? sentUsername;
      String? sentDeviceName;
      authService.onLogin = (username, password, deviceName) async {
        sentUsername = username;
        sentDeviceName = deviceName;
        return LoginResult(
          token: 'new-token',
          user: _sampleUser(),
          message: 'Login berhasil.',
        );
      };

      final ok = await viewModel.login(
        username: '  budi.santoso  ',
        password: 'secret',
      );

      expect(ok, isTrue);
      expect(sentUsername, 'budi.santoso');
      expect(sentDeviceName, 'Samsung SM-A546E');
      expect(storage.token, 'new-token');
      expect(storage.deviceId, 'device-uuid-1234');
      expect(viewModel.status, AuthStatus.authenticated);
    });

    test('login handles 422 validation error and 429 rate limit', () async {
      authService.onLogin = (u, p, d) async {
        throw const ApiException(
          statusCode: 422,
          message: 'Validation failed',
          fieldErrors: {
            'username': ['Username atau password salah.'],
          },
        );
      };

      final ok422 = await viewModel.login(username: 'budi', password: 'wrong');
      expect(ok422, isFalse);
      expect(viewModel.errorMessage, 'Username atau password salah.');
      expect(viewModel.fieldError('username'), 'Username atau password salah.');

      authService.onLogin = (u, p, d) async {
        throw const ApiException(
          statusCode: 429,
          message: 'Too Many Attempts.',
        );
      };

      final ok429 = await viewModel.login(username: 'budi', password: 'wrong');
      expect(ok429, isFalse);
      expect(viewModel.errorMessage, contains('5x/menit'));
    });

    test('logout and logoutAll clear token without resetting device_id',
        () async {
      storage.token = 'tok-1';
      await storage.getOrCreateDeviceId();

      await viewModel.logout();
      expect(authService.logoutCalls, 1);
      expect(storage.token, isNull);
      expect(storage.deviceId, 'device-uuid-1234');
      expect(viewModel.status, AuthStatus.unauthenticated);

      storage.token = 'tok-2';
      await viewModel.logoutAll();
      expect(authService.logoutAllCalls, 1);
      expect(storage.token, isNull);
      expect(storage.deviceId, 'device-uuid-1234');
    });

    test('handleUnauthorized resets state and sets session notice', () {
      viewModel.handleUnauthorized();
      expect(viewModel.status, AuthStatus.unauthenticated);
      expect(viewModel.sessionNotice, contains('Sesi Anda telah berakhir'));
    });
  });
}
