import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prep404/core/repositories/exam_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 26 Dec, live: all open exams had been removed, but every university's card
/// still counted the two of the day before.
void main() {
  test('an empty list replaces the saved one; no answer does not', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    var status = 200;
    var exams = [
      {'id': 'e1', 'institutionCode': 'EWU'}
    ];
    await http.runWithClient(() async {
      final repo = ExamRepository();
      expect(await repo.fetchLiveExams(), hasLength(1));
      status = 503;
      expect(await repo.fetchLiveExams(), hasLength(1));
      status = 200;
      exams = [];
      expect(await repo.fetchLiveExams(), isEmpty);
      status = 503;
      expect(await repo.fetchLiveExams(), isEmpty);
    },
        () => MockClient((req) async =>
            http.Response(jsonEncode({'exams': exams}), status)));
  });
}
