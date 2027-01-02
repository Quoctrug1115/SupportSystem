/// Flutter runs this before the tests of every file in this folder.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the font of the app. Tests use one with square letters otherwise, which are much wider.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  setUpAll(() async {
    final font = FontLoader('BeVietnamPro');
    for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
      font.addFont(File('assets/fonts/BeVietnamPro-$weight.ttf').readAsBytes().then(ByteData.sublistView));
    }
    await font.load();
  });
  await testMain();
}
