// 24 Dec, live: during a deploy the server needed 3 seconds for the topics. It
// answered, but the app had given up after 4 and said "Couldn't load your plan".
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:prep404/core/network/resilient_api_client.dart';

void main() {
  // The client is created once, on first use, so one mock serves every test.
  var takes = Duration.zero;
  var connected = true;
  Future<http.Response> server(http.Request r) async {
    if (!connected) throw http.ClientException('no connection');
    await Future<void>.delayed(takes);
    return http.Response('{}', 200);
  }

  Future<http.Response?> ask(
          Future<http.Response?> Function(ResilientApiClient api) request) =>
      http.runWithClient(
          () => request(ResilientApiClient()), () => MockClient(server));

  setUp(() {
    dotenv.loadFromString(
        envString: 'API_HOST=https://api.test', isOptional: true);
    takes = Duration.zero;
    connected = true;
  });

  final requests = <String, Future<http.Response?> Function(ResilientApiClient)>{
    'GET': (api) => api.getWithFallback('/x'),
    'POST': (api) => api.postWithFallback('/x', body: '{}'),
    'PUT': (api) => api.putWithFallback('/x', body: '{}'),
    'DELETE': (api) => api.deleteWithFallback('/x'),
  };

  for (final MapEntry(key: method, value: request) in requests.entries) {
    testWidgets('$method: a slow answer still arrives, but not for ever',
        (tester) async {
      http.Response? got;
      var done = false;
      void send() {
        got = null;
        done = false;
        ask((api) => request(api).then((r) {
              got = r;
              done = true;
              return r;
            }));
      }

      takes = const Duration(seconds: 12);
      send();
      await tester.pump(const Duration(seconds: 11));
      expect(done, isFalse);
      await tester.pump(const Duration(seconds: 2));
      expect(got?.statusCode, 200);

      takes = const Duration(seconds: 40);
      send();
      await tester.pump(const Duration(seconds: 16));
      expect((done, got), (true, null));
      await tester.pump(const Duration(seconds: 40));
    });
  }

  testWidgets('no connection is told at once', (tester) async {
    connected = false;
    http.Response? got = http.Response('', 200);
    ask((api) => api.getWithFallback('/x').then((r) => got = r));
    await tester.pump(const Duration(milliseconds: 100));
    expect(got, isNull);
  });
}
