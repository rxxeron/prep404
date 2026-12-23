import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prep404/core/repositories/ai_mentor_repository.dart';
import 'package:prep404/core/repositories/v2_redesign_repository.dart';
import 'package:prep404/core/services/api_client.dart';

/// Answers like the live server: an empty body announced as JSON is refused.
http.Client server(List<String> deleted) => MockClient((request) async {
      final type = request.headers.entries
          .where((h) => h.key.toLowerCase() == 'content-type');
      if (type.isNotEmpty && request.bodyBytes.isEmpty) {
        return http.Response('{"error":"bad_request"}', 400);
      }
      deleted.add('${request.method} ${request.url.path}');
      return http.Response('', request.url.path.endsWith('/me') ? 202 : 204);
    });

void main() {
  test('the profile screen can delete an account', () async {
    final deleted = <String>[];
    final client = ApiClient(
        baseUrl: 'https://api.example.test/api/v2',
        httpClient: server(deleted));
    await client.deleteAccount(reason: 'test');
    client.dispose();
    expect(deleted, ['DELETE /api/v2/me']);
  });

  // One test, because the shared client is created once per process.
  test('chats and accounts are deleted through the shared client', () async {
    final deleted = <String>[];
    await http.runWithClient(() async {
      expect(await AiMentorRepository().archiveSession('chat-1'), isTrue);
      expect(await V2RedesignRepository().deleteAccount(), isTrue);
    }, () => server(deleted));
    expect(deleted,
        ['DELETE /api/v2/ai/conversations/chat-1', 'DELETE /api/v2/me']);
  });
}
