// Encrypted connections to a server with its own certificate, as in web/start.sh. These tests use a real https server.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messagesafe/api/client.dart';

import 'fake_server.dart';

late Directory folder;

/// Makes a certificate and returns its SHA-256, both with the openssl command.
String makeCertificate(String name) {
  String openssl(List<String> arguments) {
    final result = Process.runSync('openssl', arguments, workingDirectory: folder.path);
    expect(result.exitCode, 0, reason: result.stderr);
    return result.stdout;
  }

  openssl([...'req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 2 -subj /CN=localhost'.split(' '), '-keyout', '$name.key', '-out', '$name.crt']);
  return openssl(['x509', '-in', '$name.crt', '-noout', '-fingerprint', '-sha256']).split('=').last.trim().replaceAll(':', '');
}

/// Accepts every sign-in and counts the requests.
class SecureServer {
  SecureServer(this._server) : port = _server.port {
    _server.listen((request) async {
      requests++;
      await request.drain<void>();
      request.response.headers.contentType = ContentType.json;
      request.response.write(jsonEncode(token('A', 'r1')));
      await request.response.close();
    }, onError: (_) {}); // a connection that the app refused
  }
  final HttpServer _server;
  int requests = 0;
  final int port;
  String get address => 'https://localhost:$port';
  Future<void> stop() => _server.close(force: true);

  static Future<SecureServer> start(String certificate, {int port = 0}) async {
    final context = SecurityContext()
      ..useCertificateChain('${folder.path}/$certificate.crt')
      ..usePrivateKey('${folder.path}/$certificate.key');
    return SecureServer(await HttpServer.bindSecure('localhost', port, context));
  }
}

Matcher fails(String code) => throwsA(isA<ApiError>().having((e) => e.code, 'code', code));

void main() {
  late String code;

  setUpAll(() {
    folder = Directory.systemTemp.createTempSync('messagesafe');
    code = makeCertificate('server');
    makeCertificate('other');
  });
  tearDownAll(() => folder.deleteSync(recursive: true));
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('the app uses a new certificate only after the user has confirmed it, and remembers it', () async {
    final server = await SecureServer.start('server');
    final api = Api();
    expect(await api.certificateToConfirm(server.address), code);
    await api.changeServer(server.address);
    await expectLater(api.signIn('viewer', 'secret'), fails('certificate'));
    expect(server.requests, 0); // the password never left the phone

    await api.changeServer(server.address, certificate: code);
    await api.signIn('viewer', 'secret');
    expect(api.user?.username, 'viewer');

    final afterRestart = Api();
    await afterRestart.start();
    expect(afterRestart.user?.username, 'viewer');
    await server.stop();
  });

  test('another server at the same address gets nothing', () async {
    final server = await SecureServer.start('server');
    final api = Api();
    await api.changeServer(server.address, certificate: code);
    await api.signIn('viewer', 'secret');
    await server.stop();

    final other = await SecureServer.start('other', port: server.port);
    await expectLater(api.get('/samples'), fails('certificate'));
    await expectLater(api.signIn('viewer', 'secret'), fails('certificate'));
    expect(other.requests, 0);
    await other.stop();
  });

  test('a server that does not answer, or has no https, is no certificate problem', () async {
    final server = await HttpServer.bind('localhost', 0);
    final port = server.port;
    server.listen((request) => request.response.close(), onError: (_) {});
    final api = Api();
    for (final address in ['https://localhost:$port', 'https://localhost:1']) {
      await expectLater(api.certificateToConfirm(address), fails('offline'), reason: address);
      await api.changeServer(address);
      await expectLater(api.signIn('viewer', 'secret'), fails('offline'), reason: address);
    }
    expect(await api.certificateToConfirm('http://localhost:$port'), isNull);
    await server.close(force: true);
  });
}
