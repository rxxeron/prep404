import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every Prep404 address in [text] whose whole domain is not prep404.app.
Iterable<String> wrongAddresses(String text) =>
    RegExp(r'[\w.-]+@(prep404(?:\.\w+)+)')
        .allMatches(text)
        .where((m) => m[1] != 'prep404.app')
        .map((m) => m[0]!);

void main() {
  test('only the exact domain counts as ours', () {
    expect(wrongAddresses('Email support@prep404.app. Or support@prep404.app-এ লেখো'), isEmpty);
    expect(wrongAddresses('support@prep404.com, support@prep404.app.com'),
        ['support@prep404.com', 'support@prep404.app.com']);
  });

  // prep404.com is not ours: mail sent there is lost, or read by whoever
  // registers it.
  test('the app never shows an email address outside prep404.app', () {
    final wrong = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          for (final address in wrongAddresses(file.readAsStringSync()))
            '${file.path}: $address',
    ];
    expect(wrong, isEmpty);
  });
}
