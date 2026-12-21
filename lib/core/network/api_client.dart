import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException({
    required this.message,
    this.statusCode,
  });

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({
    String? baseUrl,
    http.Client? httpClient,
  }) : baseUrl = baseUrl ?? defaultBaseUrl(),
        _http = httpClient ?? http.Client();

  static const Duration requestTimeout = Duration(seconds: 75);
  static const Duration uploadTimeout = Duration(seconds: 90);

  final String baseUrl;
  final http.Client _http;
  String? _accessToken;

  String? get accessToken => _accessToken;
  bool get hasToken => _accessToken != null && _accessToken!.isNotEmpty;

  /// Reads --dart-define=API_BASE_URL=... at build/run time.
  /// Falls back to local FastAPI when running without a define.
  static String defaultBaseUrl() {
    const defined = String.fromEnvironment('API_BASE_URL');
    if (defined.isNotEmpty) return defined;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  void setToken(String? token) {
    _accessToken = token;
  }

  void clearToken() {
    _accessToken = null;
  }

  Uri _uri(String path, [Map<String, String>? queryParameters]) {
    final cleanPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$baseUrl$cleanPath');
    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: queryParameters);
  }

  Map<String, String> _headers({bool jsonBody = true}) {
    return {
      'Accept': 'application/json',
      if (jsonBody) 'Content-Type': 'application/json',
      if (hasToken) 'Authorization': 'Bearer $_accessToken',
    };
  }

  Future<dynamic> get(
      String path, {
        Map<String, String>? query,
      }) async {
    try {
      final response = await _http
          .get(_uri(path, query), headers: _headers(jsonBody: false))
          .timeout(requestTimeout);
      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        message:
        'The server is taking a moment to wake up. Please try again in a few seconds.',
      );
    } catch (_) {
      throw const ApiException(
        message:
        'Could not reach the Home Care server. Check your internet connection and try again.',
      );
    }
  }

  Future<dynamic> post(
      String path, {
        Map<String, dynamic>? body,
      }) async {
    try {
      final response = await _http
          .post(
        _uri(path),
        headers: _headers(),
        body: body == null ? null : jsonEncode(body),
      )
          .timeout(requestTimeout);
      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        message:
        'The server is taking a moment to wake up. Please try again in a few seconds.',
      );
    } catch (_) {
      throw const ApiException(
        message:
        'Could not reach the Home Care server. Check your internet connection and try again.',
      );
    }
  }

  Future<dynamic> patch(
      String path, {
        Map<String, dynamic>? body,
      }) async {
    try {
      final response = await _http
          .patch(
        _uri(path),
        headers: _headers(),
        body: body == null ? null : jsonEncode(body),
      )
          .timeout(requestTimeout);
      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        message:
        'The server is taking a moment to wake up. Please try again in a few seconds.',
      );
    } catch (_) {
      throw const ApiException(
        message:
        'Could not reach the Home Care server. Check your internet connection and try again.',
      );
    }
  }

  Future<dynamic> delete(String path) async {
    try {
      final response = await _http
          .delete(_uri(path), headers: _headers(jsonBody: false))
          .timeout(requestTimeout);
      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        message:
        'The server is taking a moment to wake up. Please try again in a few seconds.',
      );
    } catch (_) {
      throw const ApiException(
        message:
        'Could not reach the Home Care server. Check your internet connection and try again.',
      );
    }
  }

  Future<dynamic> uploadBytes(
      String path, {
        required String fieldName,
        required String fileName,
        required List<int> bytes,
        Map<String, String>? fields,
      }) async {
    try {
      final request = http.MultipartRequest('POST', _uri(path));
      request.headers.addAll(_headers(jsonBody: false));
      if (fields != null) {
        request.fields.addAll(fields);
      }
      request.files.add(
        http.MultipartFile.fromBytes(fieldName, bytes, filename: fileName),
      );

      final streamed = await request.send().timeout(uploadTimeout);
      final response = await http.Response.fromStream(streamed);
      return _handleResponse(response);
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        message:
        'Upload timed out while the server was waking up. Please try again.',
      );
    } catch (_) {
      throw const ApiException(
        message: 'Document upload failed. Check your connection to the API.',
      );
    }
  }

  dynamic _handleResponse(http.Response response) {
    final rawBody = response.body.trim();
    dynamic decoded;
    if (rawBody.isNotEmpty) {
      try {
        decoded = jsonDecode(rawBody);
      } catch (_) {
        decoded = rawBody;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    String message = 'Request failed (${response.statusCode}).';
    if (decoded is Map<String, dynamic>) {
      final detail = decoded['detail'];
      if (detail is String && detail.isNotEmpty) {
        message = detail;
      } else if (detail is List && detail.isNotEmpty) {
        final first = detail.first;
        if (first is Map && first['msg'] is String) {
          message = first['msg'] as String;
        }
      }
    }

    throw ApiException(
      message: message,
      statusCode: response.statusCode,
    );
  }

  void dispose() {
    _http.close();
  }
}