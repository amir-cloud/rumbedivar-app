import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import 'http_client_factory.dart';
import 'app_error.dart';

/// Central HTTP client per Issue #2 Step 0:
/// Bearer inject, {success,message/code} mapping, 401-once -> POST /refresh retry.
class ApiClient {
  ApiClient({http.Client? httpClient, FlutterSecureStorage? storage})
      : _http = httpClient ?? createPlatformHttpClient(),
        _cartHttp =
            httpClient ?? createPlatformHttpClient(withCredentials: true),
        _storage = storage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(encryptedSharedPreferences: true),
              iOptions: IOSOptions(
                  accessibility: KeychainAccessibility.first_unlock_this_device),
            );

  static const Duration _timeout = Duration(seconds: 15);

  static const String _tokenKey = 'auth_token';
  static const String _wooCookieKey = 'woocommerce_cart_cookies';

  final http.Client _http;
  final http.Client _cartHttp;
  final FlutterSecureStorage _storage;

  http.Client _clientFor(String path) =>
      _usesWooSession(path) ? _cartHttp : _http;

  bool _usesWooSession(String path) =>
      path == '/cart' ||
      path.startsWith('/cart/') ||
      path == '/checkout' ||
      path == '/shipping/calculate';

  String get _apiBase {
    final base = wpBaseUrl.replaceAll(RegExp(r'/+$'), '');
    return '$base/wp-json/$wpApiNamespace';
  }

  Future<Map<String, String>> _headers({
    bool auth = true,
    bool wooSession = false,
  }) async {
    final h = <String, String>{'Content-Type': 'application/json'};
    if (auth) {
      final t = await _storage.read(key: _tokenKey);
      if (t != null && t.isNotEmpty) h['Authorization'] = 'Bearer $t';
    }
    if (!kIsWeb && wooSession) {
      final cookie = await _storage.read(key: _wooCookieKey);
      if (cookie != null && cookie.isNotEmpty) h['Cookie'] = cookie;
    }
    return h;
  }

  Future<dynamic> get(String path, {bool auth = true}) async {
    return _send(() async {
      final res = await _clientFor(path)
          .get(
            Uri.parse('$_apiBase$path'),
            headers: await _headers(
              auth: auth,
              wooSession: _usesWooSession(path),
            ),
          )
          .timeout(_timeout);
      return res;
    }, auth: auth, wooSession: _usesWooSession(path));
  }

  Future<dynamic> post(String path, Map<String, dynamic>? body,
      {bool auth = true}) async {
    return _send(() async {
      final res = await _clientFor(path)
          .post(
            Uri.parse('$_apiBase$path'),
            headers: await _headers(
              auth: auth,
              wooSession: _usesWooSession(path),
            ),
            body: jsonEncode(body ?? {}),
          )
          .timeout(_timeout);
      return res;
    }, auth: auth, wooSession: _usesWooSession(path));
  }

  Future<dynamic> put(String path, Map<String, dynamic>? body,
      {bool auth = true}) async {
    return _send(() async {
      final res = await _clientFor(path)
          .put(
            Uri.parse('$_apiBase$path'),
            headers: await _headers(
              auth: auth,
              wooSession: _usesWooSession(path),
            ),
            body: jsonEncode(body ?? {}),
          )
          .timeout(_timeout);
      return res;
    }, auth: auth, wooSession: _usesWooSession(path));
  }

  Future<dynamic> delete(String path, {bool auth = true}) async {
    return _send(() async {
      final res = await _clientFor(path)
          .delete(
            Uri.parse('$_apiBase$path'),
            headers: await _headers(
              auth: auth,
              wooSession: _usesWooSession(path),
            ),
          )
          .timeout(_timeout);
      return res;
    }, auth: auth, wooSession: _usesWooSession(path));
  }

  Future<dynamic> _send(Future<http.Response> Function() call,
      {bool auth = true, bool retried = false, bool wooSession = false}) async {
    late http.Response res;
    try {
      res = await call();
    } on TimeoutException {
      throw const AppError('network', 'مهلت اتصال به پایان رسید. لطفاً دوباره تلاش کنید.');
    } catch (_) {
      throw const AppError('network', 'خطا در اتصال به اینترنت. لطفاً اتصال خود را بررسی کنید.');
    }
    if (wooSession) await _saveWooCookies(res.headers);
    dynamic decoded;
    try {
      decoded = res.body.isEmpty ? null : jsonDecode(res.body);
    } catch (_) {
      decoded = null;
    }

    if (res.statusCode >= 200 && res.statusCode < 300) return decoded;

    // 401 -> try refresh once
    if (res.statusCode == 401 && auth && !retried) {
      final refreshed = await _tryRefresh();
      if (refreshed) {
        return _send(
          call,
          auth: auth,
          retried: true,
          wooSession: wooSession,
        );
      }
    }

    final body = decoded is Map<String, dynamic> ? decoded : null;
    throw AppError.fromResponse(res.statusCode, body);
  }

  Future<void> _saveWooCookies(Map<String, String> headers) async {
    if (kIsWeb) return;
    final setCookie = headers['set-cookie'];
    if (setCookie == null || setCookie.isEmpty) return;

    final cookies = <String, String>{};
    final existing = await _storage.read(key: _wooCookieKey);
    if (existing != null && existing.isNotEmpty) {
      for (final pair in existing.split(';')) {
        final separator = pair.indexOf('=');
        if (separator > 0) {
          cookies[pair.substring(0, separator).trim()] =
              pair.substring(separator + 1).trim();
        }
      }
    }
    final chunks = setCookie.split(RegExp(
      r',(?=\s*(?:wp_woocommerce_session_[^=;, ]+|woocommerce_items_in_cart|woocommerce_cart_hash)=)',
    ));
    for (final chunk in chunks) {
      final pair = chunk.trim().split(';').first.trim();
      final separator = pair.indexOf('=');
      if (separator < 1) continue;
      final name = pair.substring(0, separator);
      if (name.startsWith('wp_woocommerce_session_') ||
          name == 'woocommerce_items_in_cart' ||
          name == 'woocommerce_cart_hash') {
        final value = pair.substring(separator + 1);
        if (value.isEmpty) {
          cookies.remove(name);
        } else {
          cookies[name] = value;
        }
      }
    }
    if (cookies.isEmpty) {
      await _storage.delete(key: _wooCookieKey);
    } else {
      await _storage.write(
          key: _wooCookieKey,
          value: cookies.entries
              .map((entry) => '${entry.key}=${entry.value}')
              .join('; '));
    }
  }

  Future<bool> _tryRefresh() async {
    try {
      // Plugin accepts expired tokens for refresh (signature verified,
      // exp ignored) — must send the stored token, not an empty body.
      final t = await _storage.read(key: _tokenKey);
      final h = <String, String>{'Content-Type': 'application/json'};
      if (t != null && t.isNotEmpty) h['Authorization'] = 'Bearer $t';
      final res = await _http
          .post(
            Uri.parse('$_apiBase/refresh'),
            headers: h,
            body: jsonEncode({}),
          )
          .timeout(_timeout);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        final body = jsonDecode(res.body);
        if (body is Map<String, dynamic>) {
          final token = (body['token'] ?? body['data']?['token'])?.toString();
          if (token != null && token.isNotEmpty) {
            await _storage.write(key: _tokenKey, value: token);
            return true;
          }
        }
      }
    } catch (_) {
      // ignore, caller maps to 401
    }
    return false;
  }

  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  Future<String?> readToken() => _storage.read(key: _tokenKey);

  Future<void> clearToken() => _storage.delete(key: _tokenKey);
}