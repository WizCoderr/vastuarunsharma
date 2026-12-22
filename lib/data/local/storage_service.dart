import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/errors/exceptions.dart';
import '../models/user_model.dart';
import '../../domain/entities/user.dart';

class StorageService {
  static const String _tokenKey = 'auth_token';
  static const String _refreshTokenKey = 'auth_refresh_token';
  static const String _userKey = 'user_data';
  static const String _onboardingKey = 'has_seen_onboarding';
  // Not cleared on logout: the backend ties this install to the student's app slot.
  static const String _deviceIdKey = 'device_id';

  final SharedPreferences _prefs;

  StorageService(this._prefs);

  static Future<StorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  // Auth Token
  Future<void> saveToken(String token) async {
    await _prefs.setString(_tokenKey, token);
  }

  String? getToken() {
    return _prefs.getString(_tokenKey);
  }

  Future<void> deleteToken() async {
    await _prefs.remove(_tokenKey);
  }

  bool get hasToken {
    final token = getToken();
    return token != null && token.trim().isNotEmpty;
  }

  // Refresh Token
  Future<void> saveRefreshToken(String token) async {
    await _prefs.setString(_refreshTokenKey, token);
  }

  String? getRefreshToken() {
    return _prefs.getString(_refreshTokenKey);
  }

  Future<void> deleteRefreshToken() async {
    await _prefs.remove(_refreshTokenKey);
  }

  bool get hasRefreshToken {
    final token = getRefreshToken();
    return token != null && token.trim().isNotEmpty;
  }

  /// Session is present if either access or refresh token exists.
  bool get hasSession => hasToken || hasRefreshToken;

  // User Data
  Future<void> saveUser(UserModel user) async {
    try {
      final String userJson = jsonEncode(user.toJson());
      await _prefs.setString(_userKey, userJson);
    } catch (e) {
      throw CacheException('Failed to save user data');
    }
  }

  User? getUser() {
    try {
      final String? userJson = _prefs.getString(_userKey);
      if (userJson == null) {
        return null;
      }

      final Map<String, dynamic> map = jsonDecode(userJson);
      final user = UserModel.fromJson(map);
      return user;
    } catch (e, st) {
      debugPrint('StorageService: Failed to parse user data: $e');
      debugPrint(st.toString());
      return null;
    }
  }

  Future<void> deleteUser() async {
    await _prefs.remove(_userKey);
  }

  // Device identity
  String getOrCreateDeviceId() {
    final existing = _prefs.getString(_deviceIdKey);
    if (existing != null && existing.length >= 16) return existing;

    final random = Random.secure();
    final id = List<String>.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    _prefs.setString(_deviceIdKey, id);
    return id;
  }

  // Onboarding/Landing
  Future<void> setHasSeenLanding() async {
    await _prefs.setBool(_onboardingKey, true);
  }

  bool get hasSeenLanding => _prefs.getBool(_onboardingKey) ?? false;

  // Clear all auth related data
  Future<void> clearAuth() async {
    await Future.wait([deleteToken(), deleteRefreshToken(), deleteUser()]);
  }
}
