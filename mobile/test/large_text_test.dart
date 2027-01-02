/// Many people set a larger text size on their phone. No word may be cut in two, no text may be hidden, and nothing may
/// run out of the screen.
library;

import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:messagesafe/api/client.dart';
import 'package:messagesafe/main.dart';

import 'fake_server.dart';

Map<String, Object?> sample(String id, String title) =>
    {'id': id, 'title': title, 'text': 'Text of $title', 'source': 'made_up', 'label': null, 'msg_id': null, 'scenario': id};

final server = FakeServer({
  ...demo(role: 'analyst'),
  'GET /samples': [sample('A', 'Everyday English message'), sample('B1', 'English prize spam'), sample('B3', 'Fake bank asking for an OTP, in Vietnamese')],
  'GET /cases': page([caseJson()]),
  'GET /cases/summary': {'total': 1, 'pending': 1, 'scam_warnings': 1},
  'GET /cases/7': caseJson(),
  'GET /runs': (http.Request request) => (200, page([runJson(), if (request.url.queryParameters['owner'] != 'demo') runJson(id: 2, high: 0.99)])),
  'POST /runs': (http.Request _) => (201, runJson(id: 2, high: 0.99)),
  'GET /runs/2/items': page([itemJson(2, 'uncertain', 97, label: 'spam')]),
  'GET /runs/compare': {
    'a': runJson(),
    'b': runJson(id: 2, high: 0.99),
    'cost_a': 0.044,
    'cost_b': 0.063,
    'differences': [
      {'position': 2, 'msg_id': 'UCI-0002', 'label': 'spam', 'a': {'level': 'high', 'score': 97}, 'b': {'level': 'uncertain', 'score': 97}},
    ],
  },
});

/// Words that go on in the next line. A new line after a hyphen or a slash, or inside an address, is fine.
List<String> cutWords(WidgetTester tester) => [
  for (final paragraph in tester.allRenderObjects.whereType<RenderParagraph>())
    for (final word in RegExp(r'[^\s\-/]+').allMatches(paragraph.text.toPlainText().replaceAll(RegExp(r'https?://\S+'), ' ')))
      if ({for (final box in paragraph.getBoxesForSelection(TextSelection(baseOffset: word.start, extentOffset: word.end))) box.top.round()}.length > 1)
        '${word[0]} in "${paragraph.text.toPlainText()}"',
];

/// Text that needs more space than it has. Three dots at the end are fine, they say that there is more.
List<String> hiddenText(WidgetTester tester) => [
  for (final paragraph in tester.allRenderObjects.whereType<RenderParagraph>())
    if (paragraph.overflow != TextOverflow.ellipsis)
      if (paragraph.textSize.height > paragraph.size.height + 0.5 || paragraph.textSize.width > paragraph.size.width + 0.5)
        'a part of "${paragraph.text.toPlainText()}" is hidden',
];

/// Android 14 and newer enlarge small text as much as the user asked for, and large text less. Older versions enlarge
/// all text by the same factor.
class NewAndroid extends TextScaler {
  const NewAndroid(this.textScaleFactor);
  @override
  final double textScaleFactor;

  @override
  double scale(double size) => size <= 12 ? size * textScaleFactor : lerpDouble(12 * textScaleFactor, 100, (min(size, 100) - 12) / 88)!;
}

void main() {
  for (final (name, scaler) in const [
    ('100%', TextScaler.noScaling),
    ('130%', NewAndroid(1.3)),
    ('200%', NewAndroid(2)),
    ('130% on an older phone', TextScaler.linear(1.3)),
    ('200% on an older phone', TextScaler.linear(2)),
  ]) {
    testWidgets('every screen of a small phone works with text at $name', (tester) async {
      tester.view
        ..physicalSize = const Size(1080, 2340)
        ..devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      FlutterSecureStorage.setMockInitialValues({});
      final problems = <String>{};
      Future<void> look(String screen) async {
        await tester.pumpAndSettle();
        problems.addAll([for (final problem in [...cutWords(tester), ...hiddenText(tester)]) '$screen: $problem']);
        for (Object? error = tester.takeException(); error != null; error = tester.takeException()) {
          problems.add('$screen: ${'$error'.split('\n').first}');
        }
      }

      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
      }

      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData.fromView(tester.view).copyWith(textScaler: scaler),
          child: MessageSafeApp(Api(client: server.client)..start()),
        ),
      );
      await look('Sign in');
      await tester.enterText(find.byType(TextField).first, 'analyst');
      await tester.enterText(find.byType(TextField).last, 'secret');
      await tap(find.widgetWithText(FilledButton, 'Sign in'));
      await look('Home');
      await tester.scrollUntilVisible(find.text('UCI-0002'), 200, scrollable: find.byType(Scrollable).first);
      await look('Home, further down');
      await tap(find.text('UCI-0002'));
      await look('Case review');
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      for (final tab in ['Cases', 'Replay', 'Profile']) {
        await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(tab)));
        await look(tab);
      }
      await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text('Replay')));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byType(RangeSlider));
      await tester.pumpAndSettle();
      final slider = tester.getRect(find.byType(RangeSlider));
      await tester.dragFrom(Offset(slider.left + 24 + (slider.width - 48) * 0.9, slider.center.dy), Offset((slider.width - 48) * 0.09, 0));
      await tester.pumpAndSettle();
      await tap(find.widgetWithText(FilledButton, 'Run again'));
      await tester.pumpAndSettle();
      expect(find.text('RUN-002 compared with RUN-001'), findsOneWidget);
      await look('Replay with a comparison');
      expect(problems, isEmpty);
    });
  }
}
