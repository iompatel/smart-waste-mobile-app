import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../core/config.dart';
import '../core/storage/app_storage.dart';
import 'api_exception.dart';
import 'local/local_api_router.dart';

/// Centralized HTTP client for SmartWaste REST APIs and optional local SQLite router.
class ApiClient {
  ApiClient({
    required AppStorage storage,
    http.Client? client,
    LocalApiRouter? localApiRouter,
  })  : _storage = storage,
        _client = client ?? http.Client(),
        _localApiRouter = localApiRouter;

  final AppStorage _storage;
  final http.Client _client;
  final LocalApiRouter? _localApiRouter;

  static const Duration _requestTimeout = Duration(seconds: 40);
  static const Duration _wakeTimeout = Duration(seconds: 60);

  String _baseUrl({bool forceAdmin = false}) {
    if (forceAdmin || _isAdminSession()) {
      return AppConfig.adminApiBaseUrl;
    }
    return AppConfig.apiBaseUrl;
  }

  bool _isAdminSession() {
    final csrf = _storage.getAdminCsrf();
    if (csrf != null && csrf.isNotEmpty) return true;
    final rawUser = _storage.getUserJson();
    if (rawUser != null && rawUser.isNotEmpty) {
      try {
        final map = jsonDecode(rawUser);
        if (map is Map && map['role'] == 'admin') return true;
      } catch (_) {}
    }
    return false;
  }

  Future<void> wakeService({bool admin = false}) async {
    if (_localApiRouter != null) return;
    final base = admin ? AppConfig.adminApiBaseUrl : AppConfig.apiBaseUrl;
    final wakeUrl = AppConfig.wakeUrlFor(base);
    final headers = <String, String>{'Accept': 'application/json'};
    if (admin) {
      final gateAuth = _storage.getAdminGatewayAuth();
      if (gateAuth != null && gateAuth.isNotEmpty && !wakeUrl.contains('onrender.com')) {
        headers['Authorization'] = gateAuth;
      }
    }
    try {
      await _client.get(Uri.parse(wakeUrl), headers: headers).timeout(_wakeTimeout);
    } catch (_) {
      // Cold-start wake requests can close early while Render boots; caller retries once.
    }
  }

  Future<Map<String, dynamic>> getJson(
    String path, {
    bool authenticated = true,
    bool forceAdmin = false,
  }) async {
    final local = _localApiRouter;
    if (local != null) {
      final result = await local.handle('GET', path, headers: _localHeaders(authenticated));
      return _ensureObject(result);
    }

    final response = await _sendWithWake(
      method: 'GET',
      path: path,
      authenticated: authenticated,
      forceAdmin: forceAdmin,
    );
    return _decodeObject(response);
  }

  Future<List<dynamic>> getJsonList(
    String path, {
    bool authenticated = true,
    bool forceAdmin = false,
  }) async {
    final local = _localApiRouter;
    if (local != null) {
      final result = await local.handle('GET', path, headers: _localHeaders(authenticated));
      return _ensureList(result);
    }

    final response = await _sendWithWake(
      method: 'GET',
      path: path,
      authenticated: authenticated,
      forceAdmin: forceAdmin,
    );
    return _decodeList(response);
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Object? body, {
    bool authenticated = true,
    bool forceAdmin = false,
  }) async {
    final local = _localApiRouter;
    if (local != null) {
      final result = await local.handle(
        'POST',
        path,
        headers: _localHeaders(authenticated),
        body: body,
      );
      return _ensureObject(result);
    }

    final response = await _sendWithWake(
      method: 'POST',
      path: path,
      authenticated: authenticated,
      forceAdmin: forceAdmin,
      body: body ?? const <String, dynamic>{},
    );
    return _decodeObject(response);
  }

  Future<Map<String, dynamic>> putJson(
    String path,
    Object? body, {
    bool authenticated = true,
    bool forceAdmin = false,
  }) async {
    final local = _localApiRouter;
    if (local != null) {
      final result = await local.handle(
        'PUT',
        path,
        headers: _localHeaders(authenticated),
        body: body,
      );
      return _ensureObject(result);
    }

    final response = await _sendWithWake(
      method: 'PUT',
      path: path,
      authenticated: authenticated,
      forceAdmin: forceAdmin,
      body: body ?? const <String, dynamic>{},
    );
    return _decodeObject(response);
  }

  Future<Map<String, dynamic>> deleteJson(
    String path, {
    bool authenticated = true,
    bool forceAdmin = false,
  }) async {
    final local = _localApiRouter;
    if (local != null) {
      final result = await local.handle('DELETE', path, headers: _localHeaders(authenticated));
      return _ensureObject(result);
    }

    final response = await _sendWithWake(
      method: 'DELETE',
      path: path,
      authenticated: authenticated,
      forceAdmin: forceAdmin,
    );
    return _decodeObject(response);
  }

  Future<Uint8List> getBytes(
    String path, {
    bool authenticated = true,
    bool forceAdmin = false,
    String accept = 'application/pdf',
  }) async {
    if (_localApiRouter != null) {
      throw ApiException('PDF report download requires a connected backend server.', statusCode: 400);
    }
    final response = await _sendWithWake(
      method: 'GET',
      path: path,
      authenticated: authenticated,
      forceAdmin: forceAdmin,
      accept: accept,
    );
    if (response.statusCode >= 400) {
      _decodeError(response);
    }
    return response.bodyBytes;
  }

  Future<http.Response> _sendWithWake({
    required String method,
    required String path,
    required bool authenticated,
    required bool forceAdmin,
    Object? body,
    String accept = 'application/json',
  }) async {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final adminMode = forceAdmin || _isAdminSession();
    final base = _baseUrl(forceAdmin: adminMode);
    final uri = Uri.parse('$base$normalizedPath');
    final headers = _buildHeaders(
      authenticated: authenticated,
      adminMode: adminMode,
      accept: accept,
    );
    final encodedBody = body == null ? null : jsonEncode(body);

    http.Response executeOnce() {
      // Never returns synchronously; wrapped in helper below.
      throw UnimplementedError();
    }

    Future<http.Response> runRequest() async {
      switch (method) {
        case 'GET':
          return _client.get(uri, headers: headers).timeout(_requestTimeout);
        case 'POST':
          return _client.post(uri, headers: headers, body: encodedBody).timeout(_requestTimeout);
        case 'PUT':
          return _client.put(uri, headers: headers, body: encodedBody).timeout(_requestTimeout);
        case 'DELETE':
          return _client.delete(uri, headers: headers, body: encodedBody).timeout(_requestTimeout);
        default:
          throw ApiException('Unsupported HTTP method: $method');
      }
    }

    // Silence unused closure lint while preserving clarity.
    assert(() {
      // ignore: unused_local_variable
      final _ = executeOnce;
      return true;
    }());

    try {
      var response = await runRequest();
      if (_isSleepingBackend(response)) {
        await wakeService(admin: adminMode);
        response = await runRequest();
      }
      await _captureSessionCookies(response);
      return response;
    } on TimeoutException {
      await wakeService(admin: adminMode);
      try {
        final retry = await runRequest();
        await _captureSessionCookies(retry);
        return retry;
      } on TimeoutException {
        throw ApiException(
          'Service is waking up on Render or connection timed out. Please retry in a few seconds.',
        );
      }
    } on SocketException {
      throw ApiException('Unable to reach SmartWaste server. Check your internet connection.');
    }
  }

  bool _isSleepingBackend(http.Response response) {
    if (response.statusCode == 429 &&
        response.headers['x-render-routing'] == 'hibernate-rate-limited') {
      return true;
    }
    if (response.statusCode == 502 ||
        response.statusCode == 503 ||
        response.statusCode == 504) {
      final trimmed = response.body.trimLeft();
      return trimmed.isEmpty || !trimmed.startsWith('{');
    }
    return false;
  }

  Future<void> _captureSessionCookies(http.Response response) async {
    final setCookie = response.headers['set-cookie'];
    if (setCookie == null || setCookie.isEmpty) return;

    final matches = RegExp(r'(?:__Host-)?swms_admin_session=([^;\s,]+)').allMatches(setCookie);
    for (final match in matches) {
      final rawNameValue = match.group(0) ?? '';
      final value = match.group(1) ?? '';
      if (value.isEmpty) {
        await _storage.setAdminCookie(null);
      } else {
        await _storage.setAdminCookie(rawNameValue);
      }
    }
  }

  Map<String, String> _localHeaders(bool authenticated) {
    final headers = <String, String>{'Content-Type': 'application/json'};
    if (authenticated) {
      final token = _storage.getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  Map<String, String> _buildHeaders({
    required bool authenticated,
    required bool adminMode,
    String accept = 'application/json',
  }) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': accept,
    };

    if (adminMode) {
      // Edge gate Basic Auth (only used when targeting the Cloudflare Worker gate).
      final gateAuth = _storage.getAdminGatewayAuth();
      if (gateAuth != null && gateAuth.isNotEmpty) {
        headers['Authorization'] = gateAuth;
      }
      if (authenticated) {
        final cookie = _storage.getAdminCookie();
        if (cookie != null && cookie.isNotEmpty) {
          headers['Cookie'] = cookie;
        }
        final csrf = _storage.getAdminCsrf();
        if (csrf != null && csrf.isNotEmpty) {
          headers['X-Admin-CSRF'] = csrf;
        }
      }
    } else if (authenticated) {
      final token = _storage.getToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    return headers;
  }

  ApiException _decodeError(http.Response response) {
    final bodyText = response.body.trim();
    dynamic decoded;
    try {
      decoded = bodyText.isEmpty ? null : jsonDecode(bodyText);
    } catch (_) {
      decoded = null;
    }
    final code = decoded is Map ? decoded['code'] as String? : null;
    final rawMessage = decoded is Map && decoded['message'] is String
        ? decoded['message'] as String
        : null;
    final wwwAuth = (response.headers['www-authenticate'] ?? '').toLowerCase();
    final isGatewayChallenge = response.statusCode == 401 &&
        (wwwAuth.contains('basic') ||
            bodyText.toLowerCase() == 'authentication required' ||
            (rawMessage?.toLowerCase().contains('gateway') ?? false));
    if (isGatewayChallenge) {
      return ApiException(
        'Cloudflare Admin Gateway authentication required. Enter Edge Gateway credentials.',
        statusCode: response.statusCode,
        code: code ?? 'GATEWAY_AUTH_REQUIRED',
      );
    }
    final message = _isSleepingBackend(response)
        ? 'The SmartWaste service is waking up. Please wait a few seconds and try again.'
        : rawMessage ?? 'Request failed (HTTP ${response.statusCode}).';
    return ApiException(message, statusCode: response.statusCode, code: code);
  }

  Map<String, dynamic> _decodeObject(http.Response response) {
    if (response.statusCode >= 400) {
      throw _decodeError(response);
    }
    final bodyText = response.body.trim();
    if (bodyText.isEmpty) return <String, dynamic>{};
    final decoded = jsonDecode(bodyText);
    if (decoded is Map<String, dynamic>) {
      return decoded;
    }
    if (decoded is Map) {
      return decoded.cast<String, dynamic>();
    }
    throw ApiException('Unexpected response format.', statusCode: response.statusCode);
  }

  List<dynamic> _decodeList(http.Response response) {
    if (response.statusCode >= 400) {
      throw _decodeError(response);
    }
    final bodyText = response.body.trim();
    if (bodyText.isEmpty) return const <dynamic>[];
    final decoded = jsonDecode(bodyText);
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
