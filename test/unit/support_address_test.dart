import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // prep404.com is not ours: mail sent there is lost, or read by whoever
  // registers it.
  test('the app never shows an email address outside prep404.app', () {
    final wrong = [
      for (final file in Directory('lib').listSync(recursive: true))
        if (file is File && file.path.endsWith('.dart'))
          for (final m in RegExp(r'[\w.-]+@prep404\.(?!app\b)\w+')
              .allMatches(file.readAsStringSync()))
            '${file.path}: ${m[0]}',
    ];
    expect(wrong, isEmpty);
  });
}
