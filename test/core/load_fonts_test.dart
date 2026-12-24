// 24 Dec: the web app drew its first page before its fonts were there, and laid it out again for each of them.
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prep404/core/theme/app_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('fonts that never arrive hold the app up only for the limit', () async {
    var asked = 0;
    final watch = Stopwatch()..start();
    await http.runWithClient(
      () => AppTheme.loadFonts(limit: const Duration(milliseconds: 300)),
      () => MockClient((_) {
        asked++;
        return Future<http.Response>.delayed(
            const Duration(seconds: 3), () => http.Response('', 404));
      }),
    );
    expect(watch.elapsed, lessThan(const Duration(seconds: 2)));
    expect(GoogleFonts.config.allowRuntimeFetching, isTrue);
    printOnFailure('fonts asked for: $asked');
  });
}
