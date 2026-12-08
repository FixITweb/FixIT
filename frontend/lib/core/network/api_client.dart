import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiClient {
  // Shared by every ApiClient instance so any 401 can send the user to login.
  static final navigatorKey = GlobalKey<NavigatorState>();

  final Dio _dio;

  ApiClient({String? baseUrl})
      : _dio = Dio(
          BaseOptions(
            baseUrl: baseUrl ??
                const String.fromEnvironment('API_BASE_URL',
                    defaultValue: 'https://fixit-vj74.onrender.com/api/'),
            connectTimeout: const Duration(seconds: 30),
            receiveTimeout: const Duration(seconds: 30),
            headers: {
              "Content-Type": "application/json",
            },
          ),
        ) {
    // Expired access token: get a new one with the refresh token and retry once.
    _dio.interceptors.add(InterceptorsWrapper(
      onError: (error, handler) async {
        final request = error.requestOptions;
        if (error.response?.statusCode != 401 ||
            !request.headers.containsKey('Authorization') ||
            request.extra['retried'] == true ||
            !await _refreshAccessToken()) {
          return handler.next(error);
        }
        request.headers['Authorization'] = 'Bearer ${await getToken()}';
        request.extra['retried'] = true;
        try {
          handler.resolve(await _dio.fetch(request));
        } on DioException catch (e) {
          handler.next(e);
        }
      },
    ));
  }

  // Shared so several requests failing at once trigger only one refresh.
  static Future<bool>? _refreshing;

  Future<bool> _refreshAccessToken() =>
      _refreshing ??= _requestNewTokens().whenComplete(() => _refreshing = null);

  Future<bool> _requestNewTokens() async {
    final prefs = await SharedPreferences.getInstance();
    final refresh = prefs.getString('refresh_token');
    if (refresh == null) return false;
    try {
      final res = await _dio.post('auth/refresh/', data: {'refresh': refresh});
      await saveToken(res.data['access'], refresh: res.data['refresh']);
      return true;
    } catch (_) {
      return false;
    }
  }

  //  SAVE TOKEN
  Future<void> saveToken(String token, {String? refresh}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    if (refresh != null) await prefs.setString('refresh_token', refresh);
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('refresh_token');
    await prefs.remove('role');
  }

  //  GET TOKEN
  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  //  AUTH HEADER CONTROL
  Future<Options> _getAuthOptions({bool requireAuth = true}) async {
    if (!requireAuth) return Options();

    final token = await getToken();

    return Options(
      headers: token != null
          ? {
              "Authorization": "Bearer $token",
            }
          : {},
    );
  }

  //  GET
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requireAuth = true,
    Duration? receiveTimeout,
  }) async {
    try {
      final options = await _getAuthOptions(requireAuth: requireAuth);

      final response = await _dio.get(
        path,
        queryParameters: queryParameters,
        options: receiveTimeout == null
            ? options
            : options.copyWith(receiveTimeout: receiveTimeout),
      );

      return response;
    } catch (e) {
      throw _handleError(e);
    }
  }

  //  POST
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    bool requireAuth = true, // 🔥 THIS FIXES YOUR ERROR
    Duration? receiveTimeout,
  }) async {
    try {
      final options = await _getAuthOptions(requireAuth: requireAuth);

      final response = await _dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
        options: receiveTimeout == null
            ? options
            : options.copyWith(receiveTimeout: receiveTimeout),
      );

      return response;
    } catch (e) {
      throw _handleError(e);
    }
  }

  //  PUT
  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    bool requireAuth = true,
  }) async {
    try {
      final options = await _getAuthOptions(requireAuth: requireAuth);

      final response = await _dio.put(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );

      return response;
    } catch (e) {
      throw _handleError(e);
    }
  }

  // DELETE
  Future<Response> delete(
    String path, {
    Map<String, dynamic>? queryParameters,
    bool requireAuth = true,
  }) async {
    try {
      final options = await _getAuthOptions(requireAuth: requireAuth);

      final response = await _dio.delete(
        path,
        queryParameters: queryParameters,
        options: options,
      );

      return response;
    } catch (e) {
      throw _handleError(e);
    }
  }

  //  ERROR HANDLING
  Exception _handleError(dynamic error) {
    if (error is DioException) {
      switch (error.type) {
        case DioExceptionType.connectionTimeout:
          return Exception('Could not connect to the server in time');

        case DioExceptionType.sendTimeout:
          return Exception('Request timed out while sending to the server');

        case DioExceptionType.receiveTimeout:
          return Exception(
              'The server took too long to respond. If this was signup, try logging in before registering again.');

        case DioExceptionType.badResponse:
          final statusCode = error.response?.statusCode;
          // Only authenticated calls: a 401 from login (wrong password) must not log out.
          if (statusCode == 401 &&
              error.requestOptions.headers.containsKey('Authorization')) {
            _expireSession();
            return Exception('Your session has expired. Please log in again.');
          }
          final responseMessage = _responseMessage(error.response?.data);
          if (responseMessage.isEmpty) {
            return Exception(
              'Server returned HTTP ${statusCode ?? 'error'}. Please try again later.',
            );
          }
          return Exception('Server error: $statusCode - $responseMessage');

        case DioExceptionType.cancel:
          return Exception('Request cancelled');

        default:
          return Exception('Network error: ${error.message}');
      }
    }
    return Exception('Unknown error');
  }

  Future<void> _expireSession() async {
    await clearSession();
    navigatorKey.currentState
        ?.pushNamedAndRemoveUntil('/login', (route) => false);
  }

  String _responseMessage(dynamic data) {
    if (data is Map) {
      final message = data['detail'] ?? data['error'];
      return message?.toString() ?? data.toString();
    }

    if (data is String) {
      final message = data.trim();
      if (message.toLowerCase().startsWith('<')) return '';
      return message;
    }

    return data?.toString() ?? '';
  }
}
