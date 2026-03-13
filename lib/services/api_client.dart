import 'dart:convert';

import 'package:http/http.dart' as http;

import '../core/config.dart';
import '../core/storage/app_storage.dart';
import 'api_exception.dart';
import 'local/local_api_router.dart';

class ApiClient {
  ApiClient({required AppStorage storage, http.Client? client, LocalApiRouter? localApiRouter})
    : _storage = storage,
      _client = client ?? http.Client(),
      _localApiRouter = localApiRouter;

  final AppStorage _storage;
  final http.Client _client;
  final LocalApiRouter? _localApiRouter;

  String get _baseUrl => AppConfig.apiBaseUrl;

  Future<Map<String, dynamic>> getJson(String path, {bool authenticated = true}) async {
    final local = _localApiRouter;
    if (local != null) {
      final result = await local.handle('GET', path, headers: _headers(authenticated));
      return _ensureObject(result);
    }

    final response = await _client.get(
      Uri.parse('$_baseUrl$path'),
      headers: _headers(authenticated),
    );
    return _decodeObject(response);
  }

  Future<List<dynamic>> getJsonList(String path, {bool authenticated = true}) async {
    final local = _localApiRouter;
    if (local != null) {
      final result = await local.handle('GET', path, headers: _headers(authenticated));
      return _ensureList(result);
    }

    final response = await _client.get(
      Uri.parse('$_baseUrl$path'),
      headers: _headers(authenticated),
    );
    return _decodeList(response);
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Object? body, {
    bool authenticated = true,
  }) async {
    final local = _localApiRouter;
    if (local != null) {
      final result = await local.handle('POST', path, headers: _headers(authenticated), body: body);
      return _ensureObject(result);
    }

    final response = await _client.post(
      Uri.parse('$_baseUrl$path'),
      headers: _headers(authenticated),
      body: jsonEncode(body ?? const {}),
    );
    return _decodeObject(response);
  }

  Future<Map<String, dynamic>> putJson(
    String path,
    Object? body, {
    bool authenticated = true,
  }) async {
    final local = _localApiRouter;
    if (local != null) {
      final result = await local.handle('PUT', path, headers: _headers(authenticated), body: body);
      return _ensureObject(result);
    }

    final response = await _client.put(
      Uri.parse('$_baseUrl$path'),
      headers: _headers(authenticated),
      body: jsonEncode(body ?? const {}),
    );
    return _decodeObject(response);
  }

  Future<Map<String, dynamic>> deleteJson(String path, {bool authenticated = true}) async {
    final local = _localApiRouter;
    if (local != null) {
      final result = await local.handle('DELETE', path, headers: _headers(authenticated));
      return _ensureObject(result);
    }

    final response = await _client.delete(
      Uri.parse('$_baseUrl$path'),
      headers: _headers(authenticated),
    );
    return _decodeObject(response);
  }

  Map<String, String> _headers(bool authenticated) {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (authenticated) {
      final token = _storage.getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Map<String, dynamic> _decodeObject(http.Response response) {
    final bodyText = response.body.trim();
    final decoded = bodyText.isEmpty ? null : jsonDecode(bodyText);
    if (response.statusCode >= 400) {
      throw ApiException(
        (decoded is Map && decoded['message'] is String) ? decoded['message'] as String : 'Request failed.',
        statusCode: response.statusCode,
      );
    }
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    throw ApiException('Unexpected response format.', statusCode: response.statusCode);
  }

  List<dynamic> _decodeList(http.Response response) {
    final bodyText = response.body.trim();
    final decoded = bodyText.isEmpty ? null : jsonDecode(bodyText);
    if (response.statusCode >= 400) {
      throw ApiException(
        (decoded is Map && decoded['message'] is String) ? decoded['message'] as String : 'Request failed.',
        statusCode: response.statusCode,
      );
    }
    if (decoded is List) {
      return decoded;
    }
    throw ApiException('Unexpected response format.', statusCode: response.statusCode);
  }

  Map<String, dynamic> _ensureObject(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return value.cast<String, dynamic>();
    throw ApiException('Unexpected response format.');
  }

  List<dynamic> _ensureList(dynamic value) {
    if (value is List) return value;
    throw ApiException('Unexpected response format.');
  }
}
