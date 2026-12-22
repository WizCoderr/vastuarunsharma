import '../datasources/remote/auth_remote_datasource.dart';
import '../local/storage_service.dart';
import '../../core/errors/exceptions.dart';
import '../../core/auth/device_identity.dart';
import '../../core/auth/session_events.dart';
import '../models/request/forgot_password_request.dart';
import '../models/request/reset_password_request.dart';
import '../models/request/verify_reset_otp_request.dart';
import '../models/response/auth_action_response.dart';
import '../models/response/verify_reset_otp_response.dart';
import '../models/user_model.dart';

class AuthRepository {
  final StorageService _storageService;
  final AuthRemoteDataSource _remoteDataSource;

  AuthRepository(this._storageService, this._remoteDataSource);

  Future<void> _persistAuthResponse(AuthResponseBlock response) async {
    await _storageService.saveToken(response.token);
    final refreshToken = response.refreshToken;
    if (refreshToken != null && refreshToken.trim().isNotEmpty) {
      await _storageService.saveRefreshToken(refreshToken);
    }
    await _storageService.saveUser(response.user);
  }

  //  Login
  Future<UserModel> login(String email, String password) async {
    final response = await _remoteDataSource.login(
      email,
      password,
      appDeviceInfo(_storageService),
    );
    await _persistAuthResponse(response);
    return response.user;
  }

  // Register
  Future<UserModel> register(
    String email,
    String password,
    String name,
    String mobileNumber,
  ) async {
    final response = await _remoteDataSource.register(
      email,
      password,
      name,
      mobileNumber,
      appDeviceInfo(_storageService),
    );
    await _persistAuthResponse(response);
    return response.user;
  }

  Future<void> logout() async {
    try {
      await _remoteDataSource.logout();
    } catch (_) {
      // Ignore remote logout failure, ensure local cleanup happens
    }
    await _storageService.clearAuth();
  }

  /// Exchanges the stored refresh token for a new access (+ refresh) token.
  /// Returns true on success. Clears auth and returns false on failure.
  Future<bool> refreshSession() async {
    final refreshToken = _storageService.getRefreshToken();
    if (refreshToken == null || refreshToken.trim().isEmpty) {
      await _storageService.clearAuth();
      return false;
    }

    try {
      final response = await _remoteDataSource.refresh(refreshToken);
      await _persistAuthResponse(response);
      return true;
    } on SessionEndedException catch (e) {
      await _storageService.clearAuth();
      SessionEvents.end(e.message);
      return false;
    } catch (_) {
      await _storageService.clearAuth();
      return false;
    }
  }

  Future<UserModel?> fetchCurrentUser() async {
    var token = _storageService.getToken();

    // Access token missing but refresh available — renew first.
    if ((token == null || token.trim().isEmpty) &&
        _storageService.hasRefreshToken) {
      final refreshed = await refreshSession();
      if (!refreshed) return null;
      token = _storageService.getToken();
    }

    if (token == null || token.trim().isEmpty) {
      return null;
    }

    try {
      final user = await _remoteDataSource.getCurrentUser(token);
      await _storageService.saveUser(user);
      return user;
    } on AuthException {
      final refreshed = await refreshSession();
      if (!refreshed) return null;

      final newToken = _storageService.getToken();
      if (newToken == null || newToken.trim().isEmpty) {
        await _storageService.clearAuth();
        return null;
      }

      try {
        final user = await _remoteDataSource.getCurrentUser(newToken);
        await _storageService.saveUser(user);
        return user;
      } on AuthException {
        await _storageService.clearAuth();
        return null;
      }
    }
  }

  Future<AuthActionResponse> forgotPassword(ForgotPasswordRequest request) {
    return _remoteDataSource.forgotPassword(request);
  }

  Future<VerifyResetOtpResponse> verifyResetOtp(VerifyResetOtpRequest request) {
    return _remoteDataSource.verifyResetOtp(request);
  }

  Future<AuthActionResponse> resetPassword(ResetPasswordRequest request) {
    return _remoteDataSource.resetPassword(request);
  }

  Future<UserModel> updateProfile(Map<String, dynamic> data) async {
    final updatedUser = await _remoteDataSource.updateProfile(data);
    await _storageService.saveUser(updatedUser);
    return updatedUser;
  }

  Future<bool> checkAuthStatus() async {
    if (!_storageService.hasSession) {
      return false;
    }

    final user = await fetchCurrentUser();
    return user != null;
  }

  bool get hasToken => _storageService.hasSession;

  UserModel? getCurrentUser() {
    return _storageService.getUser() as UserModel?;
  }
}
