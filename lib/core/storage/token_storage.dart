import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenStorage {
  static const _accessTokenKey = 'sfh_staff_access_token';
  static const _userKey = 'sfh_staff_user';
  final FlutterSecureStorage _secure = const FlutterSecureStorage();

  Future<void> save(String accessToken, Map<String, dynamic> user) async {
    await _secure.write(key: _accessTokenKey, value: accessToken);
    await _secure.write(key: _userKey, value: jsonEncode(user));
  }

  Future<String?> readAccessToken() => _secure.read(key: _accessTokenKey);

  Future<Map<String, dynamic>?> readUser() async {
    final raw = await _secure.read(key: _userKey);
    if (raw == null) return null;
    try {
      final value = jsonDecode(raw);
      return value is Map ? Map<String, dynamic>.from(value) : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> clear() async {
    await _secure.delete(key: _accessTokenKey);
    await _secure.delete(key: _userKey);
  }
}
