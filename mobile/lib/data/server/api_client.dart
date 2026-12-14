import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../../core/security/pin_service.dart';

/// A call to the school server failed. [status] is null when the server
/// could not be reached at all (no Wi-Fi, wrong address, server off).
class ApiException implements Exception {
  const ApiException(this.status, [this.message = '']);

  final int? status;
  final String message;

  bool get offline => status == null;
  bool get signedOut => status == 401;

  @override
  String toString() => 'ApiException($status, $message)';
}

/// The school server address and this phone's sign-in token, kept in the
/// same encrypted store as the PIN.
class ServerSettings {
  ServerSettings(this._store, {String? builtIn})
    : builtIn = builtIn ?? (_buildUrl.isEmpty ? null : _buildUrl);

  final PinStore _store;
  static const _urlKey = 'ilm_server_url';
  static const _tokenKey = 'ilm_api_token';
  static const _emailKey = 'ilm_api_email';

  /// School server baked into the APK at build time
  /// (`flutter build apk --dart-define=ILM_SERVER_URL=https://...`), so
  /// teachers only sign in and never type an address. Empty in tests and
  /// local builds: the app starts offline as before.
  static const _buildUrl = String.fromEnvironment('ILM_SERVER_URL');

  /// The built-in server, or null.
  final String? builtIn;

  /// Stored value meaning "the teacher chose to work without a server",
  /// so clearing the address does not fall back to [builtIn].
  static const _offline = 'offline';

  /// The server to use: the one set on this phone, else the built-in one.
  Future<String?> url() async {
    final saved = await _store.read(_urlKey);
    if (saved == _offline) return null;
    return saved ?? builtIn;
  }

  Future<String?> token() => _store.read(_tokenKey);
  Future<String?> tokenEmail() => _store.read(_emailKey);

  Future<void> setUrl(String? url) async {
    if (url == null) {
      if (builtIn == null) {
        await _store.delete(_urlKey);
      } else {
        await _store.write(_urlKey, _offline);
      }
      await forgetToken();
    } else {
      await _store.write(_urlKey, url);
    }
  }

  Future<void> saveToken(String token, String email) async {
    await _store.write(_tokenKey, token);
    await _store.write(_emailKey, email);
  }

  Future<void> forgetToken() async {
    await _store.delete(_tokenKey);
    await _store.delete(_emailKey);
  }

  /// Cleans what the teacher typed into a base URL, or null if it cannot be
  /// used. Plain http is only allowed on the school's own network (private
  /// addresses such as 192.168.x.x); anything on the internet needs https.
  static String? normalise(String input) {
    var text = input.trim();
    if (text.isEmpty) return null;
    if (!text.contains('://')) text = 'http://$text';
    final uri = Uri.tryParse(text);
    if (uri == null || uri.host.isEmpty) return null;
    if (uri.scheme != 'https' &&
        !(uri.scheme == 'http' && isLocalHost(uri.host))) {
      return null;
    }
    final port = uri.hasPort ? ':${uri.port}' : '';
    return '${uri.scheme}://${uri.host}$port';
  }

  static bool isLocalHost(String host) {
    if (host == 'localhost' || host.endsWith('.local')) return true;
    final parts = host.split('.').map(int.tryParse).toList();
    if (parts.length != 4 || parts.any((p) => p == null || p < 0 || p > 255)) {
      return false;
    }
    final a = parts[0]!, b = parts[1]!;
    return a == 10 ||
        a == 127 ||
        (a == 192 && b == 168) ||
        (a == 172 && b >= 16 && b <= 31);
  }
}

/// JSON and multipart calls to `<base>/api/v1/` (docs/api-contract.yaml).
class ApiClient {
  ApiClient(this.baseUrl, {this.token, http.Client? client})
    : _http = client ?? http.Client();

  final String baseUrl;
  final String? token;
  final http.Client _http;
  static const timeout = Duration(seconds: 20);

  /// The free school server sleeps when nobody uses it and takes up to about
  /// a minute to wake. Sign-in waits this long, so the first sign-in of the
  /// day works instead of saying the server cannot be reached.
  static const wakeTimeout = Duration(seconds: 90);

  /// Uploads carry several recordings over school or mobile internet.
  static const uploadTimeout = Duration(seconds: 120);

  Uri _uri(String path) => Uri.parse('$baseUrl/api/v1/$path');

  Map<String, String> get _headers => {
    'Accept': 'application/json',
    if (token != null) 'Authorization': 'Token $token',
  };

  Future<Object?> get(String path, [Duration? wait]) =>
      _send(() => _http.get(_uri(path), headers: _headers), wait);

  Future<Object?> post(String path, [Object? body, Duration? wait]) => _send(
    () => _http.post(
      _uri(path),
      headers: {..._headers, 'Content-Type': 'application/json'},
      body: jsonEncode(body ?? const {}),
    ),
    wait,
  );

  Future<Object?> patch(String path, Object body) => _send(
    () => _http.patch(
      _uri(path),
      headers: {..._headers, 'Content-Type': 'application/json'},
      body: jsonEncode(body),
    ),
  );

  Future<Object?> delete(String path) =>
      _send(() => _http.delete(_uri(path), headers: _headers));

  /// Multipart POST; [files] maps part names to local file paths.
  Future<Object?> upload(
    String path, {
    required Map<String, String> fields,
    required Map<String, String> files,
  }) => _send(() async {
    final request = http.MultipartRequest('POST', _uri(path))
      ..headers.addAll(_headers)
      ..fields.addAll(fields);
    for (final MapEntry(key: name, value: file) in files.entries) {
      request.files.add(await http.MultipartFile.fromPath(name, file));
    }
    return http.Response.fromStream(await _http.send(request));
  }, uploadTimeout);

  /// The status of the last response (for 200 vs 202 vs 204).
  int? lastStatus;

  Future<Object?> _send(
    Future<http.Response> Function() call, [
    Duration? wait,
  ]) async {
    final http.Response response;
    try {
      response = await call().timeout(wait ?? timeout);
    } on TimeoutException {
      throw const ApiException(null, 'timeout');
    } on SocketException catch (e) {
      throw ApiException(null, e.message);
    } on http.ClientException catch (e) {
      throw ApiException(null, e.message);
    }
    lastStatus = response.statusCode;
    // The hosting answers for a server that is starting or down (502-504),
    // sometimes with a web page instead of JSON. Treat both like no
    // connection: the app keeps working from this phone's copy and retries.
    if (_unavailable.contains(response.statusCode)) {
      throw ApiException(null, 'server unavailable (${response.statusCode})');
    }
    var notJson = false;
    final body = response.body.isEmpty
        ? null
        : (() {
            try {
              return jsonDecode(utf8.decode(response.bodyBytes));
            } on FormatException {
              notJson = true;
              return null;
            }
          })();
    if (notJson && response.statusCode < 400) {
      throw const ApiException(null, 'server not ready');
    }
    if (response.statusCode >= 400) {
      throw ApiException(response.statusCode, _message(body));
    }
    return body;
  }

  static const _unavailable = {502, 503, 504};

  static String _message(Object? body) {
    if (body is Map) {
      if (body['detail'] case final String d) return d;
      for (final value in body.values) {
        if (value is List && value.isNotEmpty) return '${value.first}';
        if (value is String) return value;
      }
    }
    return '';
  }
}
