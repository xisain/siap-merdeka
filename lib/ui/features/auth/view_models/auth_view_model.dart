import 'package:flutter/foundation.dart';

import '../../../../core/errors/api_exception.dart';
import '../../../../data/repositories/auth_repository.dart';
import '../../../../domain/models/user_model.dart';

enum AuthStatus {
  initial,
  checking,
  authenticated,
  unauthenticated,
  networkError,
}

/// Manages authentication state across Splash, Login, Global 401 redirect,
/// and Profile screens.
class AuthViewModel extends ChangeNotifier {
  AuthViewModel({required this._authRepository});

  final AuthRepository _authRepository;

  AuthStatus _status = AuthStatus.initial;
  AuthStatus get status => _status;

  UserModel? _user;
  UserModel? get user => _user;

  bool _isSubmitting = false;
  bool get isSubmitting => _isSubmitting;

  bool _isRefreshingProfile = false;
  bool get isRefreshingProfile => _isRefreshingProfile;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  Map<String, List<String>> _fieldErrors = const {};
  Map<String, List<String>> get fieldErrors => _fieldErrors;

  String? _sessionNotice;
  String? get sessionNotice => _sessionNotice;

  String? fieldError(String field) {
    final errors = _fieldErrors[field];
    if (errors == null || errors.isEmpty) {
      return null;
    }
    return errors.first;
  }

  void clearErrors() {
    if (_errorMessage != null || _fieldErrors.isNotEmpty) {
      _errorMessage = null;
      _fieldErrors = const {};
      notifyListeners();
    }
  }

  void clearSessionNotice() {
    if (_sessionNotice != null) {
      _sessionNotice = null;
      notifyListeners();
    }
  }

  /// Checks stored Bearer token on startup via `GET /api/v1/auth/me`.
  /// Preserves the token when a network/timeout error occurs so the user can retry.
  /// When [minDuration] is provided, waits at least that long before transitioning
  /// out of the checking state (useful for keeping the splash screen visible).
  Future<void> checkSession({Duration minDuration = Duration.zero}) async {
    _status = AuthStatus.checking;
    _errorMessage = null;
    notifyListeners();

    final minDelay =
        minDuration > Duration.zero ? Future<void>.delayed(minDuration) : null;

    try {
      final restoredUser = await _authRepository.restoreSession();
      if (minDelay != null) {
        await minDelay;
      }
      if (restoredUser != null) {
        _user = restoredUser;
        _status = AuthStatus.authenticated;
      } else {
        _user = null;
        _status = AuthStatus.unauthenticated;
      }
    } on ApiException catch (e) {
      if (minDelay != null) {
        await minDelay;
      }
      _errorMessage = e.message;
      _status = AuthStatus.networkError;
    } catch (_) {
      if (minDelay != null) {
        await minDelay;
      }
      _errorMessage =
          'Gagal memeriksa sesi. Periksa koneksi internet Anda lalu coba lagi.';
      _status = AuthStatus.networkError;
    }

    notifyListeners();
  }

  /// Authenticates with `username` + `password`.
  Future<bool> login({
    required String username,
    required String password,
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    _fieldErrors = const {};
    _sessionNotice = null;
    notifyListeners();

    try {
      final loggedInUser = await _authRepository.login(
        username: username.trim(),
        password: password,
      );
      _user = loggedInUser;
      _status = AuthStatus.authenticated;
      return true;
    } on ApiException catch (e) {
      _fieldErrors = e.fieldErrors;
      if (e.isRateLimited) {
        _errorMessage =
            'Batas percobaan login terlampaui (5x/menit). Silakan tunggu 1 menit lalu coba lagi.';
      } else {
        _errorMessage = e.firstFieldError('username') ?? e.message;
      }
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat login. Silakan coba lagi.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Refreshes user profile from `GET /api/v1/auth/me`.
  Future<String?> refreshProfile() async {
    _isRefreshingProfile = true;
    notifyListeners();

    try {
      _user = await _authRepository.refreshProfile();
      return null;
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        handleUnauthorized();
      }
      return e.message;
    } catch (_) {
      return 'Gagal memuat ulang profil.';
    } finally {
      _isRefreshingProfile = false;
      notifyListeners();
    }
  }

  /// Logs out current device (`POST /api/v1/auth/logout`).
  Future<String?> logout() async {
    _isSubmitting = true;
    notifyListeners();

    try {
      await _authRepository.logout();
      _user = null;
      _errorMessage = null;
      _fieldErrors = const {};
      _status = AuthStatus.unauthenticated;
      return null;
    } on ApiException catch (e) {
      // Local token was already cleared in repository finally block.
      _user = null;
      _status = AuthStatus.unauthenticated;
      return e.message;
    } catch (_) {
      _user = null;
      _status = AuthStatus.unauthenticated;
      return 'Berhasil keluar dari perangkat ini.';
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Logs out all devices (`POST /api/v1/auth/logout-all`).
  Future<String?> logoutAll() async {
    _isSubmitting = true;
    notifyListeners();

    try {
      await _authRepository.logoutAll();
      _user = null;
      _errorMessage = null;
      _fieldErrors = const {};
      _status = AuthStatus.unauthenticated;
      return null;
    } on ApiException catch (e) {
      _user = null;
      _status = AuthStatus.unauthenticated;
      return e.message;
    } catch (_) {
      _user = null;
      _status = AuthStatus.unauthenticated;
      return 'Berhasil keluar dari seluruh perangkat.';
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Called centrally by [ApiClient] whenever a 401 response is received.
  void handleUnauthorized() {
    if (_status == AuthStatus.unauthenticated && _user == null) {
      return;
    }
    _user = null;
    _errorMessage = null;
    _fieldErrors = const {};
    _sessionNotice = 'Sesi Anda telah berakhir. Silakan login kembali.';
    _status = AuthStatus.unauthenticated;
    notifyListeners();
  }
}
