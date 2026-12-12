import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:prep404/core/repositories/study_circles_repository.dart';

void main() {
  test('parses circles overview and splits joined / suggested / others', () {
    final o = CirclesOverview.fromJson({
      'myRating': 1240,
      'myBand': 'core',
      'maxCircles': 3,
      'circles': [
        {'id': 'a', 'name': 'Engineering · Core', 'nameBn': 'ইঞ্জিনিয়ারিং · মূল', 'track': 'engineering', 'levelBand': 'core', 'memberCount': 41, 'joined': true, 'recommended': true},
        {'id': 'b', 'name': 'Medical · Core', 'track': 'medical', 'levelBand': 'core', 'memberCount': 12, 'joined': false, 'recommended': true},
        {'id': 'c', 'name': 'HSC · Core', 'track': 'hsc', 'levelBand': 'core', 'joined': false, 'recommended': false},
      ],
    });
    expect(o.myRating, 1240);
    expect(o.joined.single.id, 'a');
    expect(o.suggested.single.id, 'b');
    expect(o.others.single.id, 'c');
    expect(o.joined.single.displayName(true), 'ইঞ্জিনিয়ারিং · মূল');
    expect(o.suggested.single.displayName(true), 'Medical · Core');
  });

  test('parses circle detail with leaderboard, me and peers', () {
    final d = CircleDetail.fromJson({
      'circle': {'id': 'a', 'name': 'Engineering · Core', 'track': 'engineering', 'levelBand': 'core', 'memberCount': 41},
      'leaderboard': [
        {'rank': 1, 'name': 'Sakib R.', 'points': 88, 'isMe': false},
        {'rank': 2, 'name': 'You', 'points': 71, 'isMe': true},
      ],
      'me': {'rank': 2, 'name': 'You', 'points': 71, 'isMe': true},
      'myRating': 1240,
      'peers': [
        {'userId': 'u1', 'name': 'Nusrat M.', 'rating': 1260, 'band': 'core'},
      ],
    });
    expect(d.circle.joined, isTrue);
    expect(d.leaderboard.length, 2);
    expect(d.me!.points, 71);
    expect(d.peers.single.name, 'Nusrat M.');
  });

  test('challenge status helpers', () {
    final ch = PeerChallenge.fromJson({'id': 'x', 'status': 'pending', 'incoming': true, 'otherName': 'Tahmid H.', 'circleName': 'Engineering · Core', 'expiresAt': '2026-12-11T20:00:00Z'});
    expect(ch.isOpenIncoming, isTrue);
    expect(PeerChallenge.fromJson({'id': 'y', 'status': 'expired', 'incoming': true}).isOpenIncoming, isFalse);
  });

  test('decode surfaces the server error message', () {
    expect(
      () => StudyCirclesRepository.decode(http.Response('{"error":"You can be in 3 circles. Leave one to join another."}', 409)),
      throwsA(isA<StudyCircleException>().having((e) => e.message, 'message', contains('3 circles'))),
    );
    expect(() => StudyCirclesRepository.decode(null), throwsA(isA<StudyCircleException>()));
    expect(StudyCirclesRepository.decode(http.Response('{"success":true}', 200))['success'], isTrue);
  });
}
