class AppException implements Exception {
  final String message;
  final String? code;

  AppException(this.message, {this.code});

  @override
  String toString() => 'AppException: $message';
}

class AuthException extends AppException {
  AuthException(super.message, {super.code});
}

/// Login refused because the account is already active on another phone;
/// an approval request was sent to the admin.
class DeviceApprovalRequiredException extends AuthException {
  DeviceApprovalRequiredException(super.message)
    : super(code: 'DEVICE_APPROVAL_REQUIRED');

  @override
  String toString() => message;
}

/// The server ended this session (e.g. the account was approved on another phone).
class SessionEndedException extends AuthException {
  SessionEndedException(super.message, {super.code});

  @override
  String toString() => message;
}

class NetworkException extends AppException {
  NetworkException(super.message);
}

class CacheException extends AppException {
  CacheException(super.message);
}

class StorageException extends AppException {
  StorageException(super.message);
}

class ServerException extends AppException {
  final int? statusCode;
  ServerException(super.message, [this.statusCode]);

  @override
  String toString() => 'ServerException: $message (Status: $statusCode)';
}
