import 'package:dio/dio.dart';

class ApiClient {
  ApiClient({required this.accessToken}) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          if (accessToken.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $accessToken';
          }
          handler.next(options);
        },
      ),
    );
  }

  String accessToken;
  static const apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:6060/api',
  );

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: apiBaseUrl,
      connectTimeout: const Duration(seconds: 20),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );

  void setAccessToken(String? token) {
    accessToken = token ?? '';
  }

  Future<Map<String, dynamic>> login(String identifier, String password) async {
    final response = await _dio.post(
      '/auth/staff/login',
      data: {'identifier': identifier, 'password': password},
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> get(String path) async {
    final response = await _request(() => _dio.get(path));
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> post(
    String path, [
    Map<String, dynamic>? data,
  ]) async {
    final response = await _request(() => _dio.post(path, data: data));
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> patch(
    String path, [
    Map<String, dynamic>? data,
  ]) async {
    final response = await _request(() => _dio.patch(path, data: data));
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> delete(String path) async {
    final response = await _request(() => _dio.delete(path));
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Response<dynamic>> _request(
    Future<Response<dynamic>> Function() request,
  ) async {
    try {
      return await request();
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 401) {
        throw DioException(
          requestOptions: RequestOptions(path: request.toString()),
          type: DioExceptionType.badResponse,
          error: 'SESSION_INVALID',
        );
      }
      rethrow;
    }
  }

  Options get options => Options(
    headers: {
      if (accessToken.isNotEmpty) 'Authorization': 'Bearer $accessToken',
    },
  );

  String message(DioException error) {
    final data = error.response?.data;
    if (data is Map && data['message'] is String) {
      return data['message'].toString();
    }
    if (error.error == 'SESSION_INVALID') {
      return 'Your session has expired. Please sign in again.';
    }
    return error.message ?? 'The request could not be completed.';
  }
}
