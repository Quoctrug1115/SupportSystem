import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:messagesafe/api/models.dart';
import 'package:messagesafe/texts.dart';
import 'package:messagesafe/widgets/analysis.dart';
import 'package:provider/provider.dart';

import 'fake_server.dart';

Future<void> show(WidgetTester tester, Map<String, Object?> json) => tester.pumpWidget(
  ChangeNotifierProvider(
    create: (_) => LanguageSettings(),
    child: MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: AnalysisView(Analysis.fromJson(json), runCode: 'RUN-007'))),
    ),
  ),
);

void main() {
  test('overlapping marks cut the message into pieces that still add up to it', () {
    final analysis = Analysis.fromJson(analysisJson());
    final pieces = splitText(analysis);
    expect(pieces.map((piece) => piece.text).join(), analysis.text);
    expect(pieces, [
      (text: '😀 ', spam: false, sign: false), // the emoji counts as two positions, and the marks after it still fit
      (text: 'Claim your ', spam: false, sign: true),
      (text: 'free prize', spam: true, sign: true),
      (text: ' now', spam: false, sign: false),
    ]);
  });

  test('a message with a low score is not colored as if it were spam', () {
    expect(splitText(Analysis.fromJson(analysisJson(level: 'low', score: 2))).any((piece) => piece.spam), isFalse);
  });

  testWidgets('the score, the warning signs and the versions are shown separately', (tester) async {
    await show(tester, analysisJson());
    expect(find.text('97 / 100', findRichText: true), findsOneWidget);
    expect(find.text('Estimates spam, not fraud. Not a verdict.'), findsOneWidget);
    expect(find.text('“Claim your free prize”'), findsOneWidget);
    expect(find.text('Logistic Regression v1'), findsOneWidget);
    expect(find.text('RUN-007'), findsOneWidget);
  });

  testWidgets('without enough evidence there is a reason instead of a number, and the warning signs stay', (tester) async {
    await show(tester, analysisJson(level: 'insufficient', score: null, why: 'not_english', phrases: false));
    expect(find.text('Not enough evidence'), findsOneWidget);
    expect(find.textContaining('only knows English'), findsOneWidget);
    expect(find.textContaining('/ 100', findRichText: true), findsNothing);
    expect(find.byType(ScoreBar), findsNothing);
    expect(find.text('Promises a prize'), findsOneWidget);
  });

  testWidgets('a cleared message shows the result without quoting the text', (tester) async {
    await show(tester, analysisJson(text: null));
    expect(find.textContaining('text was cleared'), findsOneWidget);
    expect(find.text('Promises a prize'), findsOneWidget);
    expect(find.textContaining('Claim your'), findsNothing);
  });
}
