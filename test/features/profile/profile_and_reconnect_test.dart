// Dec 2026: people asked for a complete profile (picture, university, phone,
// WhatsApp, date of birth, ...), to see who the mentor is when they reply, and
// to reconnect after a session has ended.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:prep404/core/network/resilient_api_client.dart';
import 'package:prep404/core/repositories/profile_details_repository.dart';
import 'package:prep404/core/theme/app_theme.dart';
import 'package:prep404/features/human_mentor/presentation/screens/mentor_requests_screen.dart';
import 'package:prep404/features/human_mentor/presentation/screens/mentor_thread_screen.dart';
import 'package:prep404/features/profile/presentation/screens/my_profile_screen.dart';

typedef Handler = http.Response Function(http.Request req);
late Handler server;
Future<void>? Function(http.Request req)? beforeReply;

http.Response json(Object body, [int status = 200]) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status,
        headers: {'content-type': 'application/json; charset=utf-8'});

Future<void> open(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(390 * 3, 1600 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme, locale: const Locale('en'), home: screen));
  await tester.pump(const Duration(milliseconds: 50));
  await tester.pump(const Duration(milliseconds: 50));
}

Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

const mentor = {'name': 'Rafi Ahmed', 'photoUrl': null, 'university': 'BUET'};

Map<String, Object?> request(String status, {Object? card = mentor}) => {
      'id': 'r1',
      'subject': 'Integration',
      'status': status,
      'mentorName': 'Rafi Ahmed',
      'mentor': card,
      'rating': null,
      'lastMessage': 'Try substitution',
      'createdAt': '2026-12-20T10:00:00Z',
      'updatedAt': '2026-12-20T11:00:00Z',
    };

Map<String, Object?> thread(String status) => {
      'request': request(status),
      'messages': [
        {
          'id': '1',
          'authorType': 'learner',
          'authorName': 'You',
          'mentor': null,
          'body': 'help',
          'createdAt': '2026-12-20T10:00:00Z'
        },
        {
          'id': '2',
          'authorType': 'mentor',
          'authorName': 'Rafi Ahmed',
          'mentor': mentor,
          'body': 'Try substitution',
          'createdAt': '2026-12-20T11:00:00Z'
        },
      ],
    };

const emptyProfile = {
  'displayName': null,
  'email': null,
  'phone': null,
  'whatsapp': null,
  'avatarUrl': null,
  'university': null,
  'subjects': <String>[],
  'dateOfBirth': null,
  'studentId': null,
  'address': null,
  'missing': ['displayName', 'phone', 'avatarUrl'],
};

void main() {
  setUpAll(() {
    dotenv.loadFromString(envString: '', isOptional: true);
    // The app keeps one API client: create it here so it talks to `server`.
    http.runWithClient(ResilientApiClient.new,
        () => MockClient((req) async {
              await beforeReply?.call(req);
              return server(req);
            }));
  });

  testWidgets('a session shows who the mentor is: name and university',
      (tester) async {
    server = (_) => json(thread('claimed'));
    await open(tester, const MentorThreadScreen(requestId: 'r1'));
    expect(find.text('Rafi Ahmed'), findsOneWidget);
    expect(find.text('BUET'), findsOneWidget);
    // one picture in the header, one beside the mentor's message, none for you
    expect(find.text('R'), findsNWidgets(2));
  });

  testWidgets('a formula in a message is drawn, not shown as code',
      (tester) async {
    final t = thread('claimed');
    ((t['messages'] as List)[1] as Map)['body'] = r'- $v = u + at$ here';
    server = (_) => json(t);
    await open(tester, const MentorThreadScreen(requestId: 'r1'));
    expect(find.byType(Math), findsOneWidget);
    expect(find.textContaining(r'$'), findsNothing);
    // The minus stays a minus, and the text can still be copied.
    expect(find.textContaining('- '), findsOneWidget);
    expect(find.byType(SelectionArea), findsOneWidget);
  });

  testWidgets('the list of sessions shows the mentor and university',
      (tester) async {
    server = (_) => json({
          'requests': [request('answered')]
        });
    await open(tester, const MentorRequestsScreen());
    expect(find.text('Rafi Ahmed · BUET'), findsOneWidget);
  });

  testWidgets('an ended session can be reopened by writing again',
      (tester) async {
    var status = 'closed';
    final posts = <String>[];
    server = (req) {
      if (req.method == 'POST') {
        posts.add('${req.url.path} ${req.body}');
        status = 'claimed';
        return json({'status': 'claimed', 'sameMentor': true}, 201);
      }
      return json(thread(status));
    };
    await open(tester, const MentorThreadScreen(requestId: 'r1'));
    expect(find.textContaining('This session has ended'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'One more doubt');
    await tester.tap(find.byTooltip('Reconnect'));
    await settle(tester);
    expect(posts, [
      '/api/v2/mentor/requests/r1/reconnect {"body":"One more doubt"}',
    ]);
    expect(find.text('Sent. Your mentor has the session again.'),
        findsOneWidget);
    expect(find.textContaining('This session has ended'), findsNothing);
    expect(find.byTooltip('Send to mentor'), findsOneWidget);
  });

  testWidgets('after a reconnect the session is open even if the refresh fails',
      (tester) async {
    final posts = <String>[];
    server = (req) {
      if (req.method == 'POST') {
        posts.add(req.url.path.split('/').last);
        return json({'status': 'claimed', 'sameMentor': true}, 201);
      }
      return posts.isEmpty
          ? json(thread('closed'))
          : json({'error': 'forbidden', 'message': 'refresh failed'}, 403);
    };
    await open(tester, const MentorThreadScreen(requestId: 'r1'));
    await tester.enterText(find.byType(TextField), 'One more doubt');
    await tester.tap(find.byTooltip('Reconnect'));
    await settle(tester);
    expect(find.textContaining('This session has ended'), findsNothing);
    // the confirmation bar sits over the send button until it goes away
    for (var i = 0; i < 14; i++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(find.byType(SnackBar), findsNothing);
    await tester.enterText(find.byType(TextField), 'And another');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await settle(tester);
    expect(posts.first, 'reconnect');
    expect(posts, hasLength(2));
    expect(posts.last, isNot('reconnect'));
  });

  testWidgets('a refused reconnect shows the reason and keeps the message',
      (tester) async {
    server = (req) => req.method == 'POST'
        ? json({
            'error': 'too_many_open',
            'message': 'you already have 3 open questions with mentors'
          }, 429)
        : json(thread('closed'));
    await open(tester, const MentorThreadScreen(requestId: 'r1'));
    await tester.enterText(find.byType(TextField), 'One more doubt');
    await tester.tap(find.byTooltip('Reconnect'));
    await settle(tester);
    expect(find.text('you already have 3 open questions with mentors'),
        findsOneWidget);
    expect(find.text('One more doubt'), findsOneWidget);
  });

  testWidgets('a server fault while reconnecting shows its reason, not "offline"',
      (tester) async {
    server = (req) => req.method == 'POST'
        ? json({'message': 'mentor service is restarting'}, 503)
        : json(thread('closed'));
    await open(tester, const MentorThreadScreen(requestId: 'r1'));
    await tester.enterText(find.byType(TextField), 'One more doubt');
    await tester.tap(find.byTooltip('Reconnect'));
    await settle(tester);
    expect(find.text('mentor service is restarting'), findsOneWidget);
    expect(find.text('One more doubt'), findsOneWidget);
  });

  testWidgets('a slow refresh from before the reconnect does not end the session',
      (tester) async {
    var status = 'closed';
    server = (req) {
      if (req.method == 'POST') {
        status = 'claimed';
        return json({'status': 'claimed', 'sameMentor': true}, 201);
      }
      return json(thread(status));
    };
    await open(tester, const MentorThreadScreen(requestId: 'r1'));
    final slow = Completer<void>();
    addTearDown(() => beforeReply = null);
    beforeReply = (_) => slow.future;
    final refresh = tester
        .widget<RefreshIndicator>(find.byType(RefreshIndicator))
        .onRefresh();
    await tester.pump();
    beforeReply = null;
    await tester.enterText(find.byType(TextField), 'One more doubt');
    await tester.tap(find.byTooltip('Reconnect'));
    await settle(tester);
    expect(find.textContaining('This session has ended'), findsNothing);
    // the old refresh now answers with what it saw before the reconnect
    server = (_) => json(thread('closed'));
    slow.complete();
    await refresh;
    await settle(tester);
    expect(find.textContaining('This session has ended'), findsNothing);
  });

  testWidgets('a mobile number removed on purpose does not come back',
      (tester) async {
    server = (req) => json({...emptyProfile, 'displayName': 'Mitu'});
    await open(tester, const MyProfileScreen(suggestedPhone: '01712345678'));
    expect(find.text('01712345678'), findsOneWidget);
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Mobile number'), '');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(find.text('Profile saved.'), findsOneWidget);
    expect(find.text('01712345678'), findsNothing);
  });

  testWidgets('a complete profile is saved, starting from the sign-up name',
      (tester) async {
    Map<String, dynamic>? sent;
    server = (req) {
      if (req.method == 'GET') return json(emptyProfile);
      sent = jsonDecode(req.body) as Map<String, dynamic>;
      return json({
        ...emptyProfile,
        ...sent!,
        'missing': ['avatarUrl']
      });
    };
    await open(
        tester,
        const MyProfileScreen(
            suggestedName: 'Mitu', suggestedPhone: '01712345678'));
    expect(find.text('Still to add: Name, Mobile number, Picture'),
        findsOneWidget);
    Future<void> fill(String label, String value) =>
        tester.enterText(find.widgetWithText(TextFormField, label), value);
    await fill('University or college', 'BUET');
    await fill('Subjects, separated by commas', 'Physics, Math, ');
    await fill('Student ID', '1905001');
    await fill('WhatsApp number', '01812345678');
    await fill('Address', 'Dhaka');
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(sent, {
      'displayName': 'Mitu',
      'university': 'BUET',
      'subjects': ['Physics', 'Math'],
      'studentId': '1905001',
      'phone': '01712345678',
      'whatsapp': '01812345678',
      'dateOfBirth': null,
      'address': 'Dhaka',
    });
    expect(find.text('Profile saved.'), findsOneWidget);
    expect(find.text('Still to add: Picture'), findsOneWidget);
  });

  testWidgets('fields are locked while saving, so later typing is not lost',
      (tester) async {
    final reply = Completer<void>();
    server = (req) => json({...emptyProfile, 'displayName': 'Mitu'});
    beforeReply = (req) => req.method == 'PUT' ? reply.future : null;
    addTearDown(() => beforeReply = null);
    await open(tester, const MyProfileScreen());
    bool locked() => tester
        .widget<EditableText>(find.descendant(
            of: find.widgetWithText(TextFormField, 'Address'),
            matching: find.byType(EditableText)))
        .readOnly;
    expect(locked(), isFalse);
    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(locked(), isTrue);
    reply.complete();
    await settle(tester);
    expect(locked(), isFalse);
  });

  testWidgets('a date of birth can be removed', (tester) async {
    Map<String, dynamic>? sent;
    server = (req) {
      if (req.method == 'PUT') {
        sent = jsonDecode(req.body) as Map<String, dynamic>;
      }
      return json({
        ...emptyProfile,
        'displayName': 'Mitu',
        'dateOfBirth': sent == null ? '2006-05-04' : null,
      });
    };
    await open(tester, const MyProfileScreen());
    expect(find.text('2006-05-04'), findsOneWidget);
    await tester.tap(find.byTooltip('Remove date of birth'));
    await settle(tester);
    expect(find.text('2006-05-04'), findsNothing);
    await tester.tap(find.text('Save'));
    await settle(tester);
    expect(sent, containsPair('dateOfBirth', null));
  });

  testWidgets('a new picture is sent as a JPEG and typed text is kept',
      (tester) async {
    http.Request? upload;
    server = (req) {
      if (req.url.path.endsWith('/avatar')) {
        upload = req;
        return json({'avatarUrl': 'https://example.test/a.jpg'});
      }
      return json({...emptyProfile, 'displayName': 'Mitu'});
    };
    final png = img.encodePng(img.Image(width: 60, height: 30));
    await open(tester, MyProfileScreen(pickPhoto: () async => png));
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Address'), 'Dhaka');
    await tester.runAsync(() async {
      await tester.tap(find.text('Add a picture'));
      await Future<void>.delayed(const Duration(seconds: 3));
    });
    await settle(tester);
    expect(upload!.headers['content-type'], startsWith('image/jpeg'));
    final sent = img.decodeJpg(upload!.bodyBytes)!;
    expect([sent.width, sent.height], [320, 320]);
    expect(find.text('Change picture'), findsOneWidget);
    expect(find.text('Dhaka'), findsOneWidget);
  });

  testWidgets('a profile that did not load is not shown as empty',
      (tester) async {
    server = (_) => json({'error': 'forbidden', 'message': 'sign in first'}, 403);
    await open(tester, const MyProfileScreen());
    expect(find.text('sign in first'), findsOneWidget);
    expect(find.text('Save'), findsNothing);
    server = (_) => json(emptyProfile);
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.text('Save'), findsOneWidget);
  });

  test('a large photo becomes small enough to upload; other files do not', () {
    final noisy = img.Image(width: 1200, height: 900);
    for (final p in noisy) {
      p.setRgb((p.x * 37) % 255, (p.y * 91) % 255, (p.x * p.y) % 255);
    }
    final jpeg = squareProfileJpeg(img.encodePng(noisy))!;
    expect(jpeg.length, lessThan(150 * 1024));
    expect(squareProfileJpeg(Uint8List.fromList(utf8.encode('hello'))), isNull);
  });
}
