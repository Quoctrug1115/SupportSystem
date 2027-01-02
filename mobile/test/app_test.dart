import 'dart:convert';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:messagesafe/api/client.dart';
import 'package:messagesafe/main.dart';

import 'fake_server.dart';

/// Opens the app and signs in.
Future<void> open(WidgetTester tester, FakeServer server) async {
  tester.view
    ..physicalSize = const Size(1080, 2400)
    ..devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  FlutterSecureStorage.setMockInitialValues({});
  await tester.pumpWidget(MessageSafeApp(Api(client: server.client)..start()));
  await tester.pumpAndSettle();
  await tester.enterText(find.byType(TextField).first, 'viewer');
  await tester.enterText(find.byType(TextField).last, 'secret');
  await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
  await tester.pumpAndSettle();
}

/// Answers the question about the certificate without a network.
class ApiWithCertificate extends Api {
  ApiWithCertificate({required super.client});

  @override
  Future<String?> certificateToConfirm(String address) async => switch (address) {
    'https://localhost:8443' => 'E4ACD315B5830BE288C4421A45B3FBE0712453470A23C4510D5F5F0EE6141538',
    _ => throw const ApiError('offline'),
  };
}

void main() {
  testWidgets('the user compares the code of an unknown certificate before the app uses the server', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final api = ApiWithCertificate(client: FakeServer().client)..start();
    await tester.pumpWidget(MessageSafeApp(api));
    await tester.pumpAndSettle();
    Future<void> enter(String address) async {
      await tester.enterText(find.byType(TextField).last, address);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    await enter('http://192.168.1.5:8000');
    expect(find.text('This address does not start with https.'), findsOneWidget);
    await enter('https://localhost:1');
    expect(find.textContaining('The server cannot be reached'), findsOneWidget);
    await enter('https://localhost:8443');
    expect(find.text('E4AC D315 B583 0BE2 88C4'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(api.server, Api.defaultServer);

    await tester.tap(find.text('Change'));
    await tester.pumpAndSettle();
    await enter('https://localhost:8443');
    await tester.tap(find.text('It is the same'));
    await tester.pumpAndSettle();
    expect(find.text('Server: https://localhost:8443'), findsOneWidget);
    expect((await const FlutterSecureStorage().readAll())['certificate'], startsWith('E4ACD315B5830BE2'));
  });

  testWidgets('the review list starts with what needs attention and can be filtered', (tester) async {
    await open(tester, FakeServer(demo()));
    expect(find.text('Check a message'), findsOneWidget);
    expect(find.text('UCI-0002'), findsOneWidget); // high
    expect(find.text('UCI-0001'), findsOneWidget); // not enough evidence
    expect(find.text('UCI-0000'), findsNothing); // low
    await tester.tap(find.text('Messages'));
    await tester.pumpAndSettle();
    expect(find.text('UCI-0000', skipOffstage: false), findsOneWidget); // below the edge of the screen
    await tester.tap(find.text('Scam warnings'));
    await tester.pumpAndSettle();
    expect(find.text('UCI-0001'), findsNothing);
  });

  testWidgets('the keyboard stays closed after coming back from a message', (tester) async {
    await open(tester, FakeServer({...demo(), 'POST /analyze': analysisJson()}));
    for (final button in [find.text('Analyze sample'), find.text('UCI-0002')]) {
      await tester.enterText(find.byType(TextField), 'Hello');
      await tester.pump();
      expect(tester.testTextInput.isVisible, isTrue);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('Case review'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('Hello'), findsOneWidget);
      expect(tester.testTextInput.isVisible, isFalse, reason: '$button');
    }
  });

  testWidgets('a screen reader gets the text field on its own, not the whole box', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, FakeServer(demo()));
    expect(tester.getSemantics(find.byType(EditableText)).label, isNot(contains('Select or paste a sample')));
    semantics.dispose();
  });

  testWidgets('a viewer can replay a run but not start one', (tester) async {
    await open(tester, FakeServer(demo()));
    await tester.tap(find.text('Replay'));
    await tester.pumpAndSettle();
    expect(find.textContaining('needs the analyst role'), findsOneWidget);
    await tester.tap(find.byTooltip('Play'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('No messages yet.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 21));
    await tester.pumpAndSettle();
    expect(find.text('UCI-0002'), findsOneWidget);
  });

  testWidgets('a tap on a dot of the chart opens its message', (tester) async {
    await open(tester, FakeServer(demo()));
    await tester.tap(find.text('Replay'));
    await tester.pumpAndSettle();
    final chart = tester.getRect(find.byType(LineChart));
    final plot = Rect.fromLTRB(chart.left + 32, chart.top, chart.right, chart.bottom - 44); // without the axes
    Offset dot(double hour, double score) => Offset(plot.left + hour * plot.width, plot.top + (104 - score) / 120 * plot.height);
    await tester.tapAt(dot(0.2, 50)); // nothing is near
    await tester.pumpAndSettle();
    expect(find.text('Case review'), findsNothing);
    await tester.tapAt(dot(0.5, 99));
    await tester.pumpAndSettle();
    expect(find.text('Case review'), findsOneWidget);
    expect(find.text('UCI-0002'), findsOneWidget);
  });

  testWidgets('two fingers zoom into the chart, one finger scrolls the page', (tester) async {
    await open(tester, FakeServer(demo()));
    await tester.tap(find.text('Replay'));
    await tester.pumpAndSettle();
    final chart = find.byType(LineChart);
    final lastHour = find.descendant(of: chart, matching: find.text('1'));
    final before = tester.getCenter(chart);
    await tester.drag(chart, const Offset(0, -60));
    await tester.pumpAndSettle();
    expect(tester.getCenter(chart).dy, lessThan(before.dy));
    expect(lastHour, findsOneWidget);
    final left = await tester.startGesture(tester.getCenter(chart) - const Offset(20, 0));
    final right = await tester.startGesture(tester.getCenter(chart) + const Offset(20, 0));
    for (var i = 0; i < 10; i++) {
      await left.moveBy(const Offset(-10, 0));
      await right.moveBy(const Offset(10, 0));
      await tester.pump();
    }
    await left.up();
    await right.up();
    await tester.pumpAndSettle();
    expect(lastHour, findsNothing); // the chart now shows a part of the time
  });

  testWidgets('nothing is deleted, and nothing looks busy, before the user confirms', (tester) async {
    final server = FakeServer({
      ...demo(),
      'GET /cases': page([caseJson()]),
      'GET /cases/summary': {'total': 1, 'pending': 1, 'scam_warnings': 1},
      'GET /cases/7': caseJson(),
      'DELETE /cases/7': (http.Request _) => (204, null),
    });
    await open(tester, server);
    await tester.tap(find.text('Cases'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('MSG-007'));
    await tester.pumpAndSettle();
    final button = find.widgetWithText(OutlinedButton, 'Delete case');
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle(); // never ends if something is turning behind the question
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(server.paths, isNot(contains('DELETE /cases/7')));

    await tester.tap(button);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Delete case'));
    await tester.pumpAndSettle();
    expect(server.paths, contains('DELETE /cases/7'));
    expect(find.text('MSG-007 deleted.'), findsOneWidget);
  });

  testWidgets('an analyst runs the same messages with another threshold, sees the difference and keeps a note', (tester) async {
    var high = 0.9;
    dynamic sent(http.Request request) => jsonDecode(request.body);
    final server = FakeServer({
      ...demo(role: 'analyst'),
      'GET /runs': (http.Request request) => (200, page([runJson(), if (high != 0.9 && request.url.queryParameters['owner'] != 'demo') runJson(id: 2, high: high)])),
      'POST /runs': (http.Request request) {
        high = sent(request)['high'];
        return (201, runJson(id: 2, high: high));
      },
      'GET /runs/compare': (http.Request _) => (200, {
        'a': runJson(),
        'b': runJson(id: 2, high: high),
        'cost_a': 0.044,
        'cost_b': 0.063,
        'differences': [
          {'position': 2, 'msg_id': 'UCI-0002', 'label': 'spam', 'a': {'level': 'high', 'score': 97}, 'b': {'level': 'uncertain', 'score': 97}},
        ],
      }),
      'GET /runs/2/items': page([itemJson(2, 'uncertain', 97, label: 'spam')]),
      'PATCH /runs/2': runJson(id: 2),
    });
    await open(tester, server);
    await tester.tap(find.text('Replay'));
    await tester.pumpAndSettle();
    final again = find.widgetWithText(FilledButton, 'Run again');
    await tester.ensureVisible(again);
    await tester.pumpAndSettle();
    expect(tester.widget<FilledButton>(again).enabled, isFalse); // nothing was changed yet
    final slider = tester.getRect(find.byType(RangeSlider));
    await tester.dragFrom(Offset(slider.left + 24 + (slider.width - 48) * 0.9, slider.center.dy), Offset((slider.width - 48) * 0.09, 0));
    await tester.pumpAndSettle();
    await tester.tap(again);
    await tester.pumpAndSettle();
    final run = server.requests.firstWhere((request) => request.method == 'POST' && request.url.path.endsWith('/runs'));
    expect(sent(run), containsPair('high', 0.99));
    expect(sent(run), containsPair('seed', 42)); // the same messages
    expect(sent(run), containsPair('parent_id', 1));
    expect(find.text('RUN-002 compared with RUN-001'), findsOneWidget);
    expect(find.text('1 message changed'), findsOneWidget);
    expect(find.text('+0.019'), findsOneWidget);

    await tester.ensureVisible(find.byType(TextField));
    await tester.enterText(find.byType(TextField), ' Too much to review ');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save note'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save note'));
    await tester.pumpAndSettle();
    expect(sent(server.requests.last), {'note': 'Too much to review'});
    expect(find.text('Note saved for RUN-002.'), findsOneWidget);
  });

  testWidgets('when the session ends, nothing of the user stays on the screen', (tester) async {
    await open(tester, FakeServer({...demo(), 'POST /cases': (http.Request _) => (401, {'code': 'signed_out', 'detail': ''})}));
    await tester.tap(find.text('UCI-0002'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save case'));
    await tester.tap(find.text('Save case'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
    expect(find.text('UCI-0002'), findsNothing);
    expect(find.textContaining('Claim your', findRichText: true), findsNothing);
  });
}
