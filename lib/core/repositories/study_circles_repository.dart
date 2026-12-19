import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../network/resilient_api_client.dart';
import '../services/supabase_service.dart';

/// Thrown with the server's own message so screens can show it as-is.
class StudyCircleException implements Exception {
  final String message;
  final int? statusCode;
  const StudyCircleException(this.message, [this.statusCode]);
  @override
  String toString() => message;
}

class StudyCircle {
  final String id;
  final String name;
  final String? nameBn;
  final String track;
  final String levelBand;
  final String description;
  final int memberCount;
  final bool joined;
  final bool recommended;

  const StudyCircle({
    required this.id,
    required this.name,
    this.nameBn,
    required this.track,
    required this.levelBand,
    this.description = '',
    this.memberCount = 0,
    this.joined = false,
    this.recommended = false,
  });

  String displayName(bool bangla) => bangla && (nameBn?.isNotEmpty ?? false) ? nameBn! : name;

  factory StudyCircle.fromJson(Map<String, dynamic> j) => StudyCircle(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? '').toString(),
        nameBn: j['nameBn']?.toString(),
        track: (j['track'] ?? '').toString(),
        levelBand: (j['levelBand'] ?? 'core').toString(),
        description: (j['description'] ?? '').toString(),
        memberCount: (j['memberCount'] as num?)?.toInt() ?? 0,
        joined: j['joined'] == true,
        recommended: j['recommended'] == true,
      );
}

class CirclesOverview {
  final int myRating;
  final String myBand;
  final int maxCircles;
  final List<StudyCircle> circles;
  const CirclesOverview({required this.myRating, required this.myBand, required this.maxCircles, required this.circles});

  List<StudyCircle> get joined => circles.where((c) => c.joined).toList();
  List<StudyCircle> get suggested => circles.where((c) => !c.joined && c.recommended).toList();
  List<StudyCircle> get others => circles.where((c) => !c.joined && !c.recommended).toList();

  factory CirclesOverview.fromJson(Map<String, dynamic> j) => CirclesOverview(
        myRating: (j['myRating'] as num?)?.toInt() ?? 1200,
        myBand: (j['myBand'] ?? 'core').toString(),
        maxCircles: (j['maxCircles'] as num?)?.toInt() ?? 3,
        circles: (j['circles'] as List? ?? [])
            .whereType<Map>()
            .map((e) => StudyCircle.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

class LeaderboardRow {
  final int rank;
  final String name;
  final int points;
  final bool isMe;
  const LeaderboardRow({required this.rank, required this.name, required this.points, required this.isMe});
  factory LeaderboardRow.fromJson(Map<String, dynamic> j) => LeaderboardRow(
        rank: (j['rank'] as num?)?.toInt() ?? 0,
        name: (j['name'] ?? 'Learner').toString(),
        points: (j['points'] as num?)?.toInt() ?? 0,
        isMe: j['isMe'] == true,
      );
}

class CirclePeer {
  final String userId;
  final String name;
  final int rating;
  final String band;
  const CirclePeer({required this.userId, required this.name, required this.rating, required this.band});
  factory CirclePeer.fromJson(Map<String, dynamic> j) => CirclePeer(
        userId: (j['userId'] ?? '').toString(),
        name: (j['name'] ?? 'Learner').toString(),
        rating: (j['rating'] as num?)?.toInt() ?? 1200,
        band: (j['band'] ?? 'core').toString(),
      );
}

class CircleDetail {
  final StudyCircle circle;
  final List<LeaderboardRow> leaderboard;
  final LeaderboardRow? me;
  final int myRating;
  final List<CirclePeer> peers;
  const CircleDetail({required this.circle, required this.leaderboard, this.me, required this.myRating, required this.peers});

  factory CircleDetail.fromJson(Map<String, dynamic> j) => CircleDetail(
        circle: StudyCircle.fromJson(Map<String, dynamic>.from(j['circle'] as Map? ?? {})..['joined'] = true),
        leaderboard: (j['leaderboard'] as List? ?? [])
            .whereType<Map>()
            .map((e) => LeaderboardRow.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        me: j['me'] is Map ? LeaderboardRow.fromJson(Map<String, dynamic>.from(j['me'] as Map)) : null,
        myRating: (j['myRating'] as num?)?.toInt() ?? 1200,
        peers: (j['peers'] as List? ?? [])
            .whereType<Map>()
            .map((e) => CirclePeer.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
}

class PeerChallenge {
  final String id;
  final String status; // pending | accepted | declined | expired
  final String? roomCode;
  final bool incoming;
  final String otherName;
  final String circleName;
  final DateTime? expiresAt;
  const PeerChallenge({
    required this.id,
    required this.status,
    this.roomCode,
    required this.incoming,
    required this.otherName,
    required this.circleName,
    this.expiresAt,
  });

  bool get isOpenIncoming => incoming && status == 'pending';

  factory PeerChallenge.fromJson(Map<String, dynamic> j) => PeerChallenge(
        id: (j['id'] ?? '').toString(),
        status: (j['status'] ?? 'pending').toString(),
        roomCode: j['roomCode']?.toString(),
        incoming: j['incoming'] == true,
        otherName: (j['otherName'] ?? 'Learner').toString(),
        circleName: (j['circleName'] ?? '').toString(),
        expiresAt: DateTime.tryParse((j['expiresAt'] ?? '').toString()),
      );
}

class StudyCirclesRepository {
  StudyCirclesRepository({ResilientApiClient? client}) : _client = client ?? ResilientApiClient();
  final ResilientApiClient _client;

  Map<String, String> _headers() {
    final token = SupabaseService().client.auth.currentSession?.accessToken;
    return {
      'Content-Type': 'application/json',
      'X-Prep404-App-Client': AppConfig.appClientHeader,
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  static Map<String, dynamic> decode(http.Response? res, {String fallback = 'Study circles are unavailable right now.'}) {
    if (res == null) throw const StudyCircleException('No connection. Check your internet and try again.');
    Map<String, dynamic> body = {};
    try {
      body = Map<String, dynamic>.from(jsonDecode(res.body) as Map);
    } catch (_) {}
    if (res.statusCode >= 400) {
      throw StudyCircleException((body['error'] ?? fallback).toString(), res.statusCode);
    }
    return body;
  }

  Future<CirclesOverview> fetchCircles() async =>
      CirclesOverview.fromJson(decode(await _client.getWithFallback('/api/v2/community/circles', headers: _headers(), timeout: const Duration(seconds: 8))));

  Future<CircleDetail> fetchCircle(String id) async =>
      CircleDetail.fromJson(decode(await _client.getWithFallback('/api/v2/community/circles/$id', headers: _headers(), timeout: const Duration(seconds: 8))));

  Future<void> join(String id) async =>
      decode(await _client.postWithFallback('/api/v2/community/circles/$id/join', headers: _headers(), body: '{}'));

  Future<void> leave(String id) async =>
      decode(await _client.postWithFallback('/api/v2/community/circles/$id/leave', headers: _headers(), body: '{}'));

  Future<List<PeerChallenge>> fetchChallenges() async {
    final body = decode(await _client.getWithFallback('/api/v2/community/challenges', headers: _headers(), timeout: const Duration(seconds: 8)));
    return (body['challenges'] as List? ?? [])
        .whereType<Map>()
        .map((e) => PeerChallenge.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<void> sendChallenge({required String toUserId, required String circleId, required String roomCode}) async => decode(
        await _client.postWithFallback('/api/v2/community/challenges',
            headers: _headers(), body: jsonEncode({'toUserId': toUserId, 'circleId': circleId, 'roomCode': roomCode})),
      );

  /// Returns the battle room code when accepted.
  Future<String?> respond(String challengeId, {required bool accept}) async {
    final body = decode(await _client.postWithFallback('/api/v2/community/challenges/$challengeId/respond',
        headers: _headers(), body: jsonEncode({'accept': accept})));
    return body['roomCode']?.toString();
  }
}
