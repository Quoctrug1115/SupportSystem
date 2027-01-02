import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:messagesafe/api/client.dart';

import 'fake_server.dart';

const storage = FlutterSecureStorage();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({'refresh_token': 'r0'}));

  test('requests at the same moment share one renewal', () async {
    final server = FakeServer({'POST /auth/refresh': token('A', 'r1'), 'GET /samples': <Object>[], 'GET /runs': page([])});
    final api = Api(client: server.client);
    await Future.wait([api.get('/samples'), api.get('/runs'), api.get('/samples')]);
    expect(server.paths.where((path) => path == 'POST /auth/refresh'), hasLength(1));
    expect({for (final request in server.requests.skip(1)) request.headers['Authorization']}, {'Bearer A'});
  });

  test('a token that is about to expire is replaced, and only the newest refresh token is kept', () async {
    final server = FakeServer({'POST /auth/login': token('old', 'r1', seconds: 20), 'POST /auth/refresh': token('new', 'r2'), 'GET /samples': <Object>[]});
    final api = Api(client: server.client);
    await api.signIn('viewer', 'secret');
    await api.get('/samples');
    expect(server.paths, ['POST /auth/login', 'POST /auth/refresh', 'GET /samples']);
    expect(await storage.readAll(), {'refresh_token': 'r2'}); // neither the password nor the access token is stored
  });

  test('a rejected session is forgotten', () async {
    final server = FakeServer({'POST /auth/refresh': token('A', 'r1'), 'GET /samples': (http.Request _) => (401, {'code': 'signed_out', 'detail': ''})});
    final api = Api(client: server.client);
    await api.start();
    expect(api.user?.username, 'viewer');
    await expectLater(api.get('/samples'), throwsA(isA<ApiError>().having((e) => e.code, 'code', 'signed_out')));
    expect(api.user, isNull);
    expect(await storage.readAll(), isEmpty);
  });

  test('an unreachable server does not end the session', () async {
    final api = Api(client: MockClient((_) async => throw http.ClientException('no route')));
    await api.start();
    expect(api.ready, isTrue);
    await expectLater(api.get('/samples'), throwsA(isA<ApiError>().having((e) => e.code, 'code', 'offline')));
    expect(await storage.read(key: 'refresh_token'), 'r0');
  });

  test('an answer that is not from the API is a problem, not a crash', () async {
    final api = Api(client: MockClient((_) async => http.Response('<html>Welcome to the router</html>', 200)));
    await expectLater(api.signIn('viewer', 'secret'), throwsA(isA<ApiError>().having((e) => e.code, 'code', 'server')));
  });

  test('passwords are only sent over https, or to this phone itself', () {
    for (final address in ['https://192.168.1.5:8443', 'https://messagesafe.example', 'http://localhost:8000', 'http://10.0.2.2:8000']) {
      expect(Api.isSafeServer(address), isTrue, reason: address);
    }
    for (final address in ['http://192.168.1.5:8000', 'http://localhost.example.com', 'ftp://localhost', 'localhost:8000', '', 'https://']) {
      expect(Api.isSafeServer(address), isFalse, reason: address);
    }
  });
}
