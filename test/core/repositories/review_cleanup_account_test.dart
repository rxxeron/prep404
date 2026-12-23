import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';

void main() {
  test('cleanup of a withdrawn question stays with the learner who loaded it',
      () async {
    var token = 'first';
    final deletedAs = <String?>[];
    final server = MockClient((request) async {
      if (request.method == 'DELETE') {
        deletedAs.add(request.headers['Authorization']);
        return http.Response('', 204);
      }
      if (request.url.path.endsWith('/review/due')) {
        return http.Response(
            jsonEncode({
              'cards': [
                {'questionId': 'q1'}
              ]
            }),
            200);
      }
      token = 'second'; // another learner signs in while the text loads
      return http.Response(
          jsonEncode({
            'cards': [
              {'questionId': 'q1', 'status': 'gone'}
            ]
          }),
          200);
    });
    await http.runWithClient(() async {
      final cards = await V2RedesignRepository(accessToken: () => token)
          .fetchDueReviewsResult();
      expect(cards, isEmpty);
      await pumpEventQueue();
    }, () => server);
    expect(token, 'second');
    expect(deletedAs, ['Bearer first']);
  });
}
