import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../api/api_client.dart';
import '../models/auth_session.dart';
import '../storage/token_storage.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider();

  final TokenStorage _storage = TokenStorage();
  AuthSession? session;
  ApiClient api = ApiClient(accessToken: '');
  bool restoring = true;
  String? error;

  bool get isAuthenticated => session != null;

  Future<void> restoreSession() async {
    restoring = true;
    notifyListeners();
    final token = await _storage.readAccessToken();
    final user = await _storage.readUser();
    if (token != null && token.isNotEmpty && user != null) {
      final restored = AuthSession(accessToken: token, user: user);
      if (['manager', 'employee', 'cashier'].contains(restored.role)) {
        session = restored;
        api = ApiClient(accessToken: token);
      } else {
        await _storage.clear();
      }
    }
    restoring = false;
    notifyListeners();
  }

  Future<void> login(String identifier, String password) async {
    error = null;
    final loginApi = ApiClient(accessToken: '');
    try {
      final payload = await loginApi.login(identifier.trim(), password);
      final data = Map<String, dynamic>.from(payload['data'] as Map);
      final tokens = Map<String, dynamic>.from(data['tokens'] as Map);
      final user = Map<String, dynamic>.from(data['user'] as Map);
      final accessToken = tokens['accessToken']?.toString();
      if (accessToken == null || accessToken.isEmpty) {
        throw Exception('The server returned an invalid login response.');
      }
      final next = AuthSession(accessToken: accessToken, user: user);
      if (!['manager', 'employee', 'cashier'].contains(next.role)) {
        throw Exception(
          'This app supports Manager and Employee accounts only.',
        );
      }
      await _storage.save(accessToken, user);
      session = next;
      api = ApiClient(accessToken: accessToken);
      notifyListeners();
    } on DioException catch (exception) {
      error = loginApi.message(exception);
      notifyListeners();
      rethrow;
    } catch (exception) {
      error = exception.toString().replaceFirst('Exception: ', '');
      notifyListeners();
      rethrow;
    }
  }

  Future<void> refreshCurrentUser() async {
    if (session == null) return;
    final payload = await api.get('/auth/me');
    final data = Map<String, dynamic>.from(payload['data'] as Map);
    final user = Map<String, dynamic>.from(data['user'] as Map);
    final next = AuthSession(accessToken: session!.accessToken, user: user);
    await _storage.save(next.accessToken, user);
    session = next;
    notifyListeners();
  }

  Future<void> logout() async {
    try {
      await api.post('/auth/logout');
    } catch (_) {}
    await _storage.clear();
    session = null;
    api = ApiClient(accessToken: '');
    notifyListeners();
  }
}
