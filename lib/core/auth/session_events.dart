import 'dart:async';

/// Broadcasts "your session was ended by the server" (for example, the admin
/// approved this account on another phone) so the app can return to login.
class SessionEvents {
  SessionEvents._();

  static final StreamController<String> _ended =
      StreamController<String>.broadcast();
  static String? _pendingNotice;

  static Stream<String> get ended => _ended.stream;

  static void end(String message) {
    _pendingNotice = message;
    _ended.add(message);
  }

  /// The reason to show once on the login screen, if any.
  static String? takeNotice() {
    final notice = _pendingNotice;
    _pendingNotice = null;
    return notice;
  }

  /// Backend codes that mean the session is over and the user must log in again.
  static bool isSessionEndedCode(Object? code) =>
      code == 'DEVICE_SESSION_REVOKED' || code == 'SESSION_EXPIRED';
}
