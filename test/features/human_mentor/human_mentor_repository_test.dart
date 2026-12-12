import 'package:flutter_test/flutter_test.dart';
import 'package:prep404/core/repositories/human_mentor_repository.dart';

void main() {
  test('parses mentor request list', () {
    final list = parseMentorRequests('''
{"success":true,"requests":[
 {"id":"a","subject":"Integration","status":"answered","mentorName":"Mentor Rafi","rating":null,
  "lastMessage":"Try substitution","createdAt":"2026-12-11T10:00:00Z","updatedAt":"2026-12-11T11:00:00Z"},
 {"id":"b","subject":"Vectors","status":"weird","createdAt":"2026-12-10T10:00:00Z"}
]}''');
    expect(list, hasLength(2));
    expect(list[0].status, MentorRequestStatus.answered);
    expect(list[0].mentorName, 'Mentor Rafi');
    expect(list[0].canRate, isTrue);
    expect(list[1].status, MentorRequestStatus.open);
    expect(list[1].canRate, isFalse);
  });

  test('parses a thread and marks mentor messages', () {
    final t = MentorThread.fromJson({
      'request': {'id': 'a', 'subject': 'S', 'status': 'closed', 'rating': 5, 'createdAt': '2026-12-11T10:00:00Z'},
      'messages': [
        {'id': '1', 'authorType': 'learner', 'authorName': 'You', 'body': 'help', 'createdAt': '2026-12-11T10:00:00Z'},
        {'id': '2', 'authorType': 'mentor', 'authorName': 'Mentor Rafi', 'body': 'sure', 'createdAt': '2026-12-11T10:05:00Z'},
      ],
    });
    expect(t.request.rating, 5);
    expect(t.request.canRate, isFalse);
    expect(t.messages.map((m) => m.fromMentor), [false, true]);
  });

  test('contact pattern catches BD phones and emails', () {
    expect(mentorContactPattern.hasMatch('call 01712345678'), isTrue);
    expect(mentorContactPattern.hasMatch('+880 1712-345-678'), isTrue);
    expect(mentorContactPattern.hasMatch('a.b@x.com'), isTrue);
    expect(mentorContactPattern.hasMatch('x^2 + 3x = 10'), isFalse);
  });
}
