/// Talks to the API and keeps the session.
///
/// The access token lives only in memory. The refresh token is in the encrypted storage of the phone, so that
/// the user stays signed in after closing the app.
///
/// The server runs on a laptop and makes its own certificate for https, which no phone trusts by itself. The user
/// compares its code once with the one on the Privacy page of the web app. From then on, the app talks only to a
/// server with exactly this certificate.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import 'models.dart';

/// A problem with a code that the interface can translate, such as "offline" or "wrong_login".
class ApiError implements Exception {
  const ApiError(this.code, {this.detail = '', this.status = 0});
  final String code;
  final String detail;
  final int status;

  @override
  String toString() => 'ApiError($code, $status)';
}

class Api extends ChangeNotifier {
  Api({http.Client? client, this._storage = const FlutterSecureStorage()}) {
    // Only asked about certificates that the phone does not trust by itself.
    _http = client ?? IOClient(HttpClient()..badCertificateCallback = (certificate, _, _) => _sha256(certificate) == _certificate);
  }

  static const defaultServer = String.fromEnvironment('SERVER', defaultValue: 'http://localhost:8000');
  static const _timeout = Duration(seconds: 15);
  static const _early = Duration(seconds: 30);

  late final http.Client _http;
  final FlutterSecureStorage _storage;
  String _server = defaultServer;
  String? _certificate; // confirmed by the user
  String? _access;
  DateTime _accessUntil = DateTime(0);
  Future<void>? _renewing;
  User? _user;
  bool _ready = false;
  int _casesVersion = 0;

  User? get user => _user;
  bool get ready => _ready;
  String get server => _server;

  /// Goes up when cases were saved, changed or deleted, so that lists know when to load again.
  int get casesVersion => _casesVersion;
  void casesChanged() {
    _casesVersion++;
    notifyListeners();
  }

  /// Called when the app starts: continue the last session if there is one.
  Future<void> start() async {
    _server = await _storage.read(key: 'server') ?? defaultServer;
    _certificate = await _storage.read(key: 'certificate');
    try {
      if (await _storage.containsKey(key: 'refresh_token')) await _renew();
    } on ApiError {
      // The user signs in again. If the server cannot be reached, the sign-in page will say so.
    }
    _ready = true;
    notifyListeners();
  }

  /// Passwords must not travel over the network unencrypted, so http is only for the phone itself
  /// (a USB connection with `adb reverse`) and for the emulator.
  static bool isSafeServer(String address) {
    final uri = Uri.tryParse(address);
    if (uri == null || uri.host.isEmpty) return false;
    return uri.scheme == 'https' || (uri.scheme == 'http' && const {'localhost', '127.0.0.1', '10.0.2.2'}.contains(uri.host));
  }

  static String _sha256(X509Certificate certificate) => '${sha256.convert(certificate.der)}'.toUpperCase();

  /// The certificate that the user must confirm before the app can use this address.
  /// Null if there is nothing to confirm: the phone trusts it by itself, or the address uses http.
  Future<String?> certificateToConfirm(String address) async {
    final uri = Uri.parse(address);
    if (uri.scheme != 'https') return null;
    String? unknown;
    try {
      final connection = await SecureSocket.connect(
        uri.host,
        uri.port,
        onBadCertificate: (certificate) {
          unknown = _sha256(certificate);
          return false;
        },
      ).timeout(_timeout);
      connection.destroy();
      return null;
    } on Exception {
      if (unknown == null) throw const ApiError('offline');
      return unknown;
    }
  }

  Future<void> changeServer(String address, {String? certificate}) async {
    _server = address.replaceFirst(RegExp(r'/+$'), '');
    _certificate = certificate;
    await _storage.write(key: 'server', value: _server);
    await _storage.write(key: 'certificate', value: certificate);
    notifyListeners();
  }

  Future<void> signIn(String username, String password) async =>
      _keep(await _send('POST', '/auth/login', body: {'username': username, 'password': password, 'client': 'mobile'}));

  Future<void> signOut() async {
    try {
      await post('/auth/logout');
    } on ApiError {
      // The phone forgets the session in any case.
    }
    await _forget();
  }

  Future<dynamic> get(String path, [Json query = const {}]) => _call('GET', path, query: query);
  Future<dynamic> post(String path, [Object? body]) => _call('POST', path, body: body);
  Future<dynamic> patch(String path, Object body) => _call('PATCH', path, body: body);
  Future<dynamic> delete(String path) => _call('DELETE', path);

  Future<dynamic> _call(String method, String path, {Json query = const {}, Object? body}) async {
    if (_access == null || DateTime.now().isAfter(_accessUntil)) {
      // Requests at the same moment share one renewal, because a refresh token works only once.
      await (_renewing ??= _renew().whenComplete(() => _renewing = null));
    }
    try {
      return await _send(method, path, query: query, body: body, token: _access);
    } on ApiError catch (error) {
      if (error.status == 401) await _forget();
      rethrow;
    }
  }

  Future<void> _renew() async {
    final token = await _storage.read(key: 'refresh_token');
    if (token == null) throw const ApiError('not_signed_in', status: 401);
    try {
      await _keep(await _send('POST', '/auth/refresh', body: {'refresh_token': token}));
    } on ApiError catch (error) {
      if (error.status == 401) await _forget();
      rethrow;
    }
  }

  Future<void> _keep(dynamic answer) async {
    await _storage.write(key: 'refresh_token', value: answer['refresh_token']);
    _access = answer['access_token'];
    _accessUntil = DateTime.now().add(Duration(seconds: answer['expires_in']) - _early);
    _user = User.fromJson(answer['user']);
    notifyListeners();
  }

  Future<void> _forget() async {
    _access = null;
    _user = null;
    await _storage.delete(key: 'refresh_token');
    notifyListeners();
  }

  Future<dynamic> _send(String method, String path, {Json query = const {}, Object? body, String? token}) async {
    final parameters = {
      for (final MapEntry(:key, :value) in query.entries)
        if (value != null) key: '$value',
    };
    final request = http.Request(method, Uri.parse('$_server/api/v1$path').replace(queryParameters: parameters.isEmpty ? null : parameters));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    final http.Response answer;
    try {
      answer = await http.Response.fromStream(await _http.send(request).timeout(_timeout)).timeout(_timeout);
    } on HandshakeException catch (error) {
      // Nothing was sent. Without the certificate error, there is just no server at the other end of the USB cable.
      throw ApiError('${error.osError?.message}'.contains('CERTIFICATE_VERIFY_FAILED') ? 'certificate' : 'offline');
    } on Exception {
      throw const ApiError('offline'); // no connection, or no answer in time
    }
    if (answer.statusCode >= 502) throw ApiError('offline', status: answer.statusCode);
    final dynamic data;
    try {
      data = answer.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(answer.bodyBytes));
    } on FormatException {
      throw ApiError('server', status: answer.statusCode); // something else than our API answered
    }
    if (answer.statusCode < 300) return data;
    final problem = data is Json ? data : const <String, dynamic>{};
    throw ApiError(problem['code'] ?? 'server', detail: problem['detail'] ?? '', status: answer.statusCode);
  }
}
