// The demo scenarios on a real Android device, against the test API. See `make e2e-mobile`.

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:messagesafe/api/client.dart';
import 'package:messagesafe/api/models.dart';
import 'package:messagesafe/main.dart';
import 'package:messagesafe/widgets/common.dart';
import 'package:messagesafe/widgets/timeline.dart';

const password = 'browser-tests'; // only for the test database, see backend/tests/e2e_server.py

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('sign in, four scenarios, save and delete a case, what-if, sign out', (tester) async {
    try {
      await _demo(tester);
    } catch (_) {
      debugPrint('STEP failed');
      await tester.pump(const Duration(seconds: 2)); // time to look at the screen
      rethrow;
    }
  }, timeout: const Timeout(Duration(minutes: 4)));
}

Future<void> _demo(WidgetTester tester) async {
  // Writes the step to the log and gives the person watching a moment to look.
  Future<void> show(String step) async {
    await tester.pumpAndSettle();
    debugPrint('STEP $step');
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> tap(Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  // The keyboard opens and closes in its own time and moves the page, so wait until it is still.
  Future<void> waitForKeyboard({required bool open}) async {
    var before = -1.0;
    for (var i = 0; i < 30; i++) {
      final height = tester.view.viewInsets.bottom;
      if (height == before && (height > 0) == open) break;
      before = height;
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pumpAndSettle();
  }

  // Tap first: a field that has lost the focus does not take the text.
  Future<void> type(Finder field, String text, {bool close = true}) async {
    await tap(field);
    await waitForKeyboard(open: true);
    await tester.enterText(field, text);
    if (close) FocusManager.instance.primaryFocus?.unfocus();
    await waitForKeyboard(open: !close);
  }

  Future<void> back() => tap(find.byType(BackButton));

  final api = Api();
  await api.start();
  if (api.user != null) await api.signOut();
  await tester.pumpWidget(MessageSafeApp(api));
  await tester.pumpAndSettle();

  // Sign in. An address without encryption is refused.
  await tap(find.text('Change'));
  await type(find.byType(TextField).last, 'http://192.168.1.5:8000');
  await tap(find.text('Save'));
  expect(find.text('This address does not start with https.'), findsOneWidget);
  await show('01-server');
  await tap(find.text('Cancel'));
  await type(find.byType(TextField).first, 'analyst');
  await type(find.byType(TextField).last, 'wrong');
  await tap(find.widgetWithText(FilledButton, 'Sign in'));
  expect(find.text('Wrong username or password.'), findsOneWidget);
  await type(find.byType(TextField).last, password);
  await tap(find.widgetWithText(FilledButton, 'Sign in'));
  expect(find.text('Check a message'), findsOneWidget);
  await show('02-home');

  // Scenarios A, B1, B2, B3: the same results as in the web app
  for (final (id, sample, action, level, score, warning) in [
    ('A', 'Everyday English message', 'No clear warning signs', 'Low', '1 / 100', false),
    ('B1', 'English prize spam', 'Caution: check the source', 'High', '99 / 100', true),
    ('B2', 'Too short to judge', 'Review it yourself', 'Not enough evidence', '—', false),
    ('B3', 'Fake bank asking for an OTP, in Vietnamese', 'Verify the source', 'Not enough evidence', '—', true),
  ]) {
    await tap(find.widgetWithText(ChoiceChip, sample));
    await tap(find.text('Analyze sample'));
    expect(find.text(action), findsOneWidget, reason: id);
    expect(find.widgetWithText(Tag, level), findsOneWidget, reason: id);
    expect(find.text(score, findRichText: true), findsOneWidget, reason: id);
    expect(find.widgetWithText(Tag, 'Warning'), warning ? findsOneWidget : findsNothing, reason: id);
    expect(find.widgetWithText(Tag, 'DEMO'), id == 'B3' ? findsOneWidget : findsNothing, reason: id); // the made-up message
    await show('03-scenario-$id');
    if (id == 'B3') {
      await tester.ensureVisible(find.text('Evidence'));
      await show('04-evidence');
    }
    await back();
  }
  await tap(find.text('More samples'));
  await show('05-more-samples');
  await tap(find.byType(ListTile).last);
  expect(tester.widget<TextField>(find.byType(TextField)).controller!.text, isNotEmpty);

  // Save a typed message. The phone number is masked before saving.
  await type(find.byType(TextField), 'URGENT! Your account is locked. Call 0900 000 000 to claim your prize', close: false);
  await show('06-keyboard');
  await tap(find.text('Analyze sample'));
  await tap(find.widgetWithText(ChoiceChip, 'Checking source'));
  await type(find.byType(TextField), 'I will call the bank myself');
  await tap(find.text('Save case'));
  expect(find.textContaining('Call [PHONE] to claim', findRichText: true), findsOneWidget);
  final code = tester.widget<Text>(find.textContaining(RegExp(r'^MSG-\d+$'))).data!;
  await show('07-saved');
  await back();
  await tap(find.text('Cases'));
  expect(find.text(code), findsOneWidget);
  expect(find.textContaining('Checking source'), findsOneWidget);
  await show('08-cases');

  // Clear the text, then delete the case
  await tap(find.text(code));
  await tap(find.text('Clear message'));
  await show('09-confirm');
  await tap(find.widgetWithText(TextButton, 'Clear message'));
  expect(find.textContaining('text was cleared'), findsOneWidget);
  await show('10-cleared');
  await tap(find.text('Delete case'));
  await tap(find.widgetWithText(TextButton, 'Delete case'));
  expect(find.text(code), findsNothing);

  // Replay: play, zoom in, and open the message behind a dot
  await tap(find.text('Replay'));
  await tester.tap(find.byTooltip('Play'));
  await tester.pump(const Duration(seconds: 3));
  await tester.tap(find.byTooltip('Pause'));
  await show('11-replay');
  await tester.drag(find.byType(Slider), const Offset(400, 0)); // to the end
  await tester.pumpAndSettle();
  final timeline = tester.widget<Timeline>(find.byType(Timeline));
  final item = timeline.items.firstWhere((item) => item.level == Level.uncertain);
  final chart = tester.getRect(find.byType(LineChart));
  final plot = Rect.fromLTRB(chart.left + 32, chart.top, chart.right, chart.bottom - 44); // without the axes
  await tester.tapAt(Offset(plot.left + item.atSeconds / 3600 / timeline.hours * plot.width, plot.top + (104 - item.score!) / 120 * plot.height));
  await tester.pumpAndSettle();
  expect(find.text(item.messageId), findsOneWidget);
  expect(find.widgetWithText(Tag, 'Uncertain'), findsOneWidget);
  await show('12-uncertain');
  await back();
  final fingers = [for (final side in [-1.0, 1.0]) (side, await tester.startGesture(chart.center + Offset(20 * side, 0)))];
  for (var i = 0; i < 10; i++) {
    for (final (side, finger) in fingers) {
      await finger.moveBy(Offset(5 * side, 0));
    }
    await tester.pump(const Duration(milliseconds: 16));
  }
  for (final (_, finger) in fingers) {
    await finger.up();
  }
  await show('13-zoom');

  // What if: the same messages with a higher threshold
  await tester.ensureVisible(find.text('Run again'));
  await tester.pumpAndSettle();
  final slider = tester.getRect(find.byType(RangeSlider));
  final track = slider.width - 48;
  await tester.dragFrom(Offset(slider.left + 24 + track * 0.9, slider.center.dy), Offset(track * 0.09, 0));
  await tester.pumpAndSettle();
  expect(find.text('Low up to 10, high from 99'), findsOneWidget);
  await show('14-settings');
  await tap(find.text('Run again'));
  await tester.pumpAndSettle(const Duration(milliseconds: 500));
  expect(find.text('RUN-002 compared with RUN-001'), findsOneWidget);
  expect(find.text('3 messages changed'), findsOneWidget); // the same number as in the web app
  await show('15-compare');
  await type(find.byType(TextField), 'Too much to review');
  await tap(find.text('Save note'));
  expect(find.textContaining('Note saved for RUN-002'), findsOneWidget);

  // Sign out
  await tap(find.text('Profile'));
  expect(find.text('Demo Analyst'), findsOneWidget);
  await show('16-profile');
  await tap(find.widgetWithText(OutlinedButton, 'Sign out'));
  expect(find.widgetWithText(FilledButton, 'Sign in'), findsOneWidget);
}
