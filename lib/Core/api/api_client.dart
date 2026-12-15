import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/io_client.dart';
import 'package:http/http.dart' as http;

import 'package:azmode/Core/storage/token_storage.dart';

import 'api_endpoints.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({required this.baseUrl, TokenStorage? tokenStorage})
    : _tokenStorage = tokenStorage ?? TokenStorage.instance;

  final String baseUrl;
  final TokenStorage _tokenStorage;

  late final http.Client _httpClient = _createHttpClient();

  bool _isRefreshing = false;

  // ============================================================
  // HTTP CLIENT
  // ============================================================

  http.Client _createHttpClient() {
    // فقط در Debug و روی دسکتاپ از Proxy استفاده می‌کنیم.
    //
    // Production و Android/iOS همچنان بدون Proxy کار می‌کنند.
    if (kDebugMode &&
        (Platform.isLinux || Platform.isWindows || Platform.isMacOS)) {
      final ioClient = HttpClient();

      ioClient.findProxy = (uri) {
        return 'PROXY 127.0.0.1:10808';
      };

      return IOClient(ioClient);
    }

    return http.Client();
  }

  // ============================================================
  // GET
  // ============================================================

  Future<dynamic> get(
    String endpoint, {
    bool requiresAuth = false,
    Map<String, String>? headers,
  }) {
    return _request(
      method: 'GET',
      endpoint: endpoint,
      requiresAuth: requiresAuth,
      headers: headers,
    );
  }

  // ============================================================
  // POST
  // ============================================================

  Future<dynamic> post(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requiresAuth = false,
    Map<String, String>? headers,
  }) {
    return _request(
      method: 'POST',
      endpoint: endpoint,
      body: body,
      requiresAuth: requiresAuth,
      headers: headers,
    );
  }

  // ============================================================
  // PUT
  // ============================================================

  Future<dynamic> put(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requiresAuth = false,
    Map<String, String>? headers,
  }) {
    return _request(
      method: 'PUT',
      endpoint: endpoint,
      body: body,
      requiresAuth: requiresAuth,
      headers: headers,
    );
  }

  // ============================================================
  // PATCH
  // ============================================================

  Future<dynamic> patch(
    String endpoint, {
    Map<String, dynamic>? body,
    bool requiresAuth = false,
    Map<String, String>? headers,
  }) {
    return _request(
      method: 'PATCH',
      endpoint: endpoint,
      body: body,
      requiresAuth: requiresAuth,
      headers: headers,
    );
  }

  // ============================================================
  // DELETE
  // ============================================================

  Future<dynamic> delete(
    String endpoint, {
    bool requiresAuth = false,
    Map<String, String>? headers,
  }) {
    return _request(
      method: 'DELETE',
      endpoint: endpoint,
      requiresAuth: requiresAuth,
      headers: headers,
    );
  }

  // ============================================================
  // POST MULTIPART
  // ============================================================

  Future<dynamic> postMultipart(
    String endpoint, {
    Map<String, String>? fields,
    List<http.MultipartFile>? files,
    bool requiresAuth = false,
    Map<String, String>? headers,
  }) async {
    final uri = Uri.parse('$baseUrl$endpoint');

    final requestHeaders = <String, String>{
      'Accept': 'application/json',
      ...?headers,
    };

    if (requiresAuth) {
      final accessToken = await _tokenStorage.getAccessToken();

      if (accessToken == null || accessToken.isEmpty) {
        throw ApiException(
          'برای انجام این درخواست باید وارد حساب شوید.',
          statusCode: 401,
        );
      }

      requestHeaders['Authorization'] = 'Bearer $accessToken';
    }

    try {
      final request = http.MultipartRequest('POST', uri);

      request.headers.addAll(requestHeaders);

      if (fields != null) {
        request.fields.addAll(fields);
      }

      if (files != null) {
        request.files.addAll(files);
      }

      print('=== MULTIPART DEBUG ===');
      print('POST URL: $uri');
      print('Fields count: ${request.fields.length}');
      print('Files count: ${request.files.length}');
      print('Starting request.send() through custom HTTP client...');

      // مهم:
      // به جای request.send() از _httpClient.send(request) استفاده می‌کنیم
      // تا Multipart هم از Proxy استفاده کند.
      final streamedResponse = await _httpClient
          .send(request)
          .timeout(const Duration(seconds: 30));

      print('request.send() completed');

      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 401 && requiresAuth) {
        final refreshed = await _refreshAccessToken();

        if (refreshed) {
          return await postMultipart(
            endpoint,
            fields: fields,
            files: files,
            requiresAuth: requiresAuth,
            headers: headers,
          );
        } else {
          await _tokenStorage.clearTokens();

          throw ApiException(
            'نشست شما منقضی شده است. لطفاً دوباره وارد شوید.',
            statusCode: 401,
          );
        }
      }

      return _handleResponse(response);
    } on TimeoutException {
      throw ApiException('زمان اتصال به سرور به پایان رسید.');
    } on ApiException {
      rethrow;
    } catch (e) {
      print('Multipart error: $e');
      throw ApiException('خطا در برقراری ارتباط با سرور.');
    }
  }

  // ============================================================
  // PATCH MULTIPART
  // ============================================================

  Future<dynamic> patchMultipart(
    String endpoint, {
    Map<String, String>? fields,
    List<http.MultipartFile>? files,
    bool requiresAuth = false,
    Map<String, String>? headers,
  }) async {
    final uri = Uri.parse('$baseUrl$endpoint');

    final requestHeaders = <String, String>{
      'Accept': 'application/json',
      ...?headers,
    };

    if (requiresAuth) {
      final accessToken = await _tokenStorage.getAccessToken();

      if (accessToken == null || accessToken.isEmpty) {
        throw ApiException(
          'برای انجام این درخواست باید وارد حساب شوید.',
          statusCode: 401,
        );
      }

      requestHeaders['Authorization'] = 'Bearer $accessToken';
    }

    try {
      final request = http.MultipartRequest('PATCH', uri);

      request.headers.addAll(requestHeaders);

      if (fields != null) {
        request.fields.addAll(fields);
      }

      if (files != null) {
        request.files.addAll(files);
      }

      print('=== MULTIPART DEBUG ===');
      print('PATCH URL: $uri');
      print('Fields count: ${request.fields.length}');
      print('Files count: ${request.files.length}');
      print('Starting request.send() through custom HTTP client...');

      final streamedResponse = await _httpClient
          .send(request)
          .timeout(const Duration(seconds: 30));

      print('request.send() completed');

      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 401 && requiresAuth) {
        final refreshed = await _refreshAccessToken();

        if (refreshed) {
          return await patchMultipart(
            endpoint,
            fields: fields,
            files: files,
            requiresAuth: requiresAuth,
            headers: headers,
          );
        } else {
          await _tokenStorage.clearTokens();

          throw ApiException(
            'نشست شما منقضی شده است. لطفاً دوباره وارد شوید.',
            statusCode: 401,
          );
        }
      }

      return _handleResponse(response);
    } on TimeoutException {
      throw ApiException('زمان اتصال به سرور به پایان رسید.');
    } on ApiException {
      rethrow;
    } catch (e) {
      print('Multipart PATCH error: $e');
      throw ApiException('خطا در برقراری ارتباط با سرور.');
    }
  }

  // ============================================================
  // GENERAL REQUEST
  // ============================================================

  Future<dynamic> _request({
    required String method,
    required String endpoint,
    Map<String, dynamic>? body,
    bool requiresAuth = false,
    Map<String, String>? headers,
    bool allowRefresh = true,
  }) async {
    final uri = Uri.parse('$baseUrl$endpoint');

    final requestHeaders = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      ...?headers,
    };

    if (requiresAuth) {
      final accessToken = await _tokenStorage.getAccessToken();

      if (accessToken == null || accessToken.isEmpty) {
        throw ApiException(
          'برای انجام این درخواست باید وارد حساب شوید.',
          statusCode: 401,
        );
      }

      requestHeaders['Authorization'] = 'Bearer $accessToken';
    }

    try {
      final response = await _sendRequest(
        method: method,
        uri: uri,
        headers: requestHeaders,
        body: body,
      );

      // Access Token منقضی شده
      if (response.statusCode == 401 && requiresAuth && allowRefresh) {
        final refreshed = await _refreshAccessToken();

        if (refreshed) {
          return await _request(
            method: method,
            endpoint: endpoint,
            body: body,
            requiresAuth: requiresAuth,
            headers: headers,
            allowRefresh: false,
          );
        } else {
          await _tokenStorage.clearTokens();

          throw ApiException(
            'نشست شما منقضی شده است. لطفاً دوباره وارد شوید.',
            statusCode: 401,
          );
        }
      }

      return _handleResponse(response);
    } on TimeoutException {
      throw ApiException('زمان اتصال به سرور به پایان رسید.');
    } on ApiException {
      rethrow;
    } catch (e) {
      print('HTTP request error: $e');
      throw ApiException('خطا در برقراری ارتباط با سرور.');
    }
  }

  // ============================================================
  // SEND REQUEST
  // ============================================================

  Future<http.Response> _sendRequest({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    Map<String, dynamic>? body,
  }) async {
    final encodedBody = body == null ? null : jsonEncode(body);

    switch (method) {
      case 'GET':
        return _httpClient
            .get(uri, headers: headers)
            .timeout(const Duration(seconds: 20));

      case 'POST':
        return _httpClient
            .post(uri, headers: headers, body: encodedBody)
            .timeout(const Duration(seconds: 20));

      case 'PUT':
        return _httpClient
            .put(uri, headers: headers, body: encodedBody)
            .timeout(const Duration(seconds: 20));

      case 'PATCH':
        return _httpClient
            .patch(uri, headers: headers, body: encodedBody)
            .timeout(const Duration(seconds: 20));

      case 'DELETE':
        return _httpClient
            .delete(uri, headers: headers)
            .timeout(const Duration(seconds: 20));

      default:
        throw ApiException('HTTP method is not supported: $method');
    }
  }

  // ============================================================
  // REFRESH TOKEN
  // ============================================================

  Future<bool> _refreshAccessToken() async {
    if (_isRefreshing) {
      return false;
    }

    _isRefreshing = true;

    try {
      final refreshToken = await _tokenStorage.getRefreshToken();

      if (refreshToken == null || refreshToken.isEmpty) {
        return false;
      }

      final uri = Uri.parse('$baseUrl${ApiEndpoints.refresh}');

      // مهم:
      // این درخواست هم باید از همان Proxy استفاده کند.
      final response = await _httpClient
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'refresh': refreshToken}),
          )
          .timeout(const Duration(seconds: 20));

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return false;
      }

      final data = jsonDecode(response.body);

      if (data is! Map<String, dynamic>) {
        return false;
      }

      final newAccessToken = data['access']?.toString();

      if (newAccessToken == null || newAccessToken.isEmpty) {
        return false;
      }

      await _tokenStorage.saveTokens(
        accessToken: newAccessToken,
        refreshToken: refreshToken,
      );

      return true;
    } catch (e) {
      print('Token refresh error: $e');
      return false;
    } finally {
      _isRefreshing = false;
    }
  }

  // ============================================================
  // RESPONSE HANDLER
  // ============================================================

  dynamic _handleResponse(http.Response response) {
    final statusCode = response.statusCode;

    dynamic data;

    if (response.body.isNotEmpty) {
      try {
        data = jsonDecode(response.body);
      } catch (_) {
        data = response.body;
      }
    }

    if (statusCode >= 200 && statusCode < 300) {
      return data;
    }

    throw ApiException(
      _extractErrorMessage(data, statusCode),
      statusCode: statusCode,
    );
  }

  // ============================================================
  // ERROR MESSAGE
  // ============================================================

  String _extractErrorMessage(dynamic data, int statusCode) {
    if (data is Map<String, dynamic>) {
      if (data['detail'] != null) {
        return data['detail'].toString();
      }

      if (data['message'] != null) {
        return data['message'].toString();
      }

      if (data['error'] != null) {
        return data['error'].toString();
      }

      if (data.isNotEmpty) {
        return data.values.map((value) => value.toString()).join('\n');
      }
    }

    switch (statusCode) {
      case 400:
        return 'اطلاعات ارسال‌شده صحیح نیست.';

      case 401:
        return 'احراز هویت انجام نشده است.';

      case 403:
        return 'شما اجازه انجام این کار را ندارید.';

      case 404:
        return 'درخواست موردنظر پیدا نشد.';

      case 409:
        return 'این درخواست با وضعیت فعلی سازگار نیست.';

      case 422:
        return 'اطلاعات ارسال‌شده قابل پردازش نیست.';

      case 500:
        return 'خطای داخلی سرور رخ داده است.';

      default:
        return 'خطای سرور: $statusCode';
    }
  }
}
