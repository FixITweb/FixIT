import 'package:dio/dio.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../error/exceptions.dart';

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

  //  ERROR HANDLING: every failure becomes one sentence a user can act on.
  AppException _handleError(dynamic error) {
    if (error is! DioException) {
      return const AppException('Something went wrong. Please try again.');
    }
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return const AppException(
            'The server is taking too long to respond. Please try again in a moment.');
      case DioExceptionType.badResponse:
        return _statusError(error);
      default:
        return const AppException(
            "Can't reach FixIT. Check your internet connection and try again.");
    }
  }

  AppException _statusError(DioException error) {
    final statusCode = error.response?.statusCode ?? 0;
    // Only authenticated calls: a 401 from login (wrong password) must not log out.
    if (statusCode == 401 &&
        error.requestOptions.headers.containsKey('Authorization')) {
      _expireSession();
      return const AppException('Your session has expired. Please log in again.');
    }
    // Server-side crashes carry technical text; never show it.
    if (statusCode >= 500) {
      return const AppException(
          'Something went wrong on our side. Please try again later.');
    }
    final serverMessage = _responseMessage(error.response?.data);
    if (serverMessage.isNotEmpty) return AppException(serverMessage);
    if (statusCode == 403) {
      return const AppException("You don't have permission to do that.");
    }
    if (statusCode == 404) {
      return const AppException("We couldn't find that. It may have been removed.");
    }
    return const AppException('Something went wrong. Please try again.');
  }

  Future<void> _expireSession() async {
    await clearSession();
    navigatorKey.currentState
        ?.pushNamedAndRemoveUntil('/login', (route) => false);
  }

  /// The readable sentence in a 4xx body: {"error": ".."}, {"detail": ".."}
  /// or a form error such as {"username": ["A user with that username already exists."]}.
  String _responseMessage(dynamic data) {
    if (data is Map && data.isNotEmpty) {
      final value = data['error'] ?? data['detail'] ?? data['message'] ?? data.values.first;
      return _responseMessage(value);
    }
    if (data is List && data.isNotEmpty) return _responseMessage(data.first);
    if (data is String && !data.trimLeft().startsWith('<')) return data.trim();
    return '';
  }
}
