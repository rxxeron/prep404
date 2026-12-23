import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/models/question.dart';
import '../../../../core/network/session_renewal.dart';
import '../../../../core/services/cache_service.dart';
import '../../../../core/services/supabase_service.dart';

/// Opens the battle socket. Replaceable so tests can run a real local server.
typedef BattleSocketConnector = WebSocketChannel Function(
    Uri uri, List<String> protocols);

enum BattleStatus {
  idle,
  loadingPrograms,
  waitingInQueue,
  roomCreated,
  readyCountdown,
  questionActive,
  roundSummary,
  finished,
  error,
}

class DuelUniversity {
  final String id;
  final String code;
  final String shortName;
  final String fullName;
  final List<DuelProgram> programs;

  const DuelUniversity({
    required this.id,
    required this.code,
    required this.shortName,
    required this.fullName,
    required this.programs,
  });

  factory DuelUniversity.fromJson(Map<String, dynamic> json) {
    final rawPatterns =
        (json['patterns'] as List? ?? json['formats'] as List? ?? []);
    final programList = rawPatterns
        .whereType<Map>()
        .map((p) => DuelProgram.fromJson(Map<String, dynamic>.from(p)))
        .toList();
    final code =
        (json['code'] ?? json['institutionCode'] ?? '').toString();
    return DuelUniversity(
      id: (json['id'] ?? code).toString(),
      code: code,
      shortName: (json['short_name'] ?? code).toString(),
      fullName: (json['full_name'] ?? code).toString(),
      programs: programList,
    );
  }
}

class DuelProgram {
  final String id;
  final String name;
  final String slug;
  final List<String> sections;

  const DuelProgram({
    required this.id,
    required this.name,
    required this.slug,
    required this.sections,
  });

  factory DuelProgram.fromJson(Map<String, dynamic> json) {
    final rawSections = (json['sections'] as List? ?? []);
    final secNames = rawSections.map((s) {
      if (s is Map) {
        return (s['name'] ?? s['subjectCode'] ?? 'Section').toString();
      }
      return s.toString();
    }).toList();

    return DuelProgram(
      id: (json['id'] ?? json['code'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? json['code'] ?? '').toString(),
      sections: secNames,
    );
  }
}

class BattlePlayer {
  final String id;
  final String name;
  final String college;
  final String avatarUrl;
  final int score;
  final bool hasAnswered;
  final int roundPoints;

  const BattlePlayer({
    required this.id,
    required this.name,
    this.college = 'Candidate',
    required this.avatarUrl,
    this.score = 0,
    this.hasAnswered = false,
    this.roundPoints = 0,
  });

  BattlePlayer copyWith({
    String? id,
    int? score,
    bool? hasAnswered,
    String? name,
    String? college,
    int? roundPoints,
  }) {
    return BattlePlayer(
      id: id ?? this.id,
      name: name ?? this.name,
      college: college ?? this.college,
      avatarUrl: avatarUrl,
      score: score ?? this.score,
      hasAnswered: hasAnswered ?? this.hasAnswered,
      roundPoints: roundPoints ?? this.roundPoints,
    );
  }
}

class BattleSummary {
  final int totalBattles;
  final int wins;
  final int losses;
  final int draws;
  final int winRate;

  const BattleSummary({
    this.totalBattles = 0,
    this.wins = 0,
    this.losses = 0,
    this.draws = 0,
    this.winRate = 0,
  });

  factory BattleSummary.fromJson(Map<String, dynamic> json) {
    return BattleSummary(
      totalBattles: (json['totalBattles'] as num?)?.toInt() ?? 0,
      wins: (json['wins'] as num?)?.toInt() ?? 0,
      losses: (json['losses'] as num?)?.toInt() ?? 0,
      draws: (json['draws'] as num?)?.toInt() ?? 0,
      winRate: (json['winRate'] as num?)?.toInt() ?? 0,
    );
  }
}

class BattleRoomParticipant {
  final String id;
  final String name;
  final String college;
  final bool isHost;

  const BattleRoomParticipant({
    required this.id,
    required this.name,
    this.college = '',
    this.isHost = false,
  });
}

class BattleHistoryItem {
  final String id;
  final String roomCode;
  final String track;
  final String status;
  final String outcome; // 'victory' | 'defeat' | 'draw'
  final int yourScore;
  final int opponentScore;
  final String opponentName;
  final String opponentCollege;
  final DateTime createdAt;

  const BattleHistoryItem({
    required this.id,
    required this.roomCode,
    required this.track,
    required this.status,
    required this.outcome,
    required this.yourScore,
    required this.opponentScore,
    required this.opponentName,
    required this.opponentCollege,
    required this.createdAt,
  });

  factory BattleHistoryItem.fromJson(Map<String, dynamic> json) {
    final opponents = (json['opponents'] as List? ?? const [])
        .whereType<Map>()
        .map((o) => (o['score'] as num?)?.toInt() ?? 0)
        .toList();
    final mine = (json['score'] as num?)?.toInt() ?? 0;
    final best = opponents.isEmpty ? 0 : opponents.reduce((a, b) => a > b ? a : b);
    return BattleHistoryItem(
      id: (json['id'] ?? '').toString(),
      roomCode: '',
      track: (json['format_code'] ?? 'open').toString(),
      status: 'finished',
      outcome: mine > best ? 'victory' : (mine == best ? 'draw' : 'defeat'),
      yourScore: mine,
      opponentScore: best,
      opponentName: opponents.length > 1
          ? '${opponents.length} opponents'
          : 'Opponent',
      opponentCollege: json['mode'] == 'room' ? 'Private room' : 'Quick match',
      createdAt: DateTime.tryParse(json['finished_at']?.toString() ?? '')
              ?.toLocal() ??
          DateTime.now(),
    );
  }
}

class BattleState {
  final BattleStatus status;
  final String? roomId;
  final String? roomCode;
  final String? universityCode;
  final String? programSlug;
  final String? currentSection;
  final List<String> sections;
  final BattlePlayer? myPlayer;
  final BattlePlayer? opponentPlayer;
  final Question? currentQuestion;
  final int currentQuestionIndex;
  final int totalQuestions;
  final int timeRemainingSeconds;
  final String? selectedOptionId;
  final String? opponentSelectedOptionId;
  final String? correctOptionId;
  final bool showRoundResult;
  final String? queueWaitingMessage;
  final String? errorMessage;
  final bool isVictory;
  final bool isDraw;
  final List<DuelUniversity> universities;
  final DuelUniversity? selectedUniversity;
  final DuelProgram? selectedProgram;
  final List<BattleHistoryItem> matchHistory;
  final BattleSummary? matchSummary;
  final bool isLoadingHistory;
  final int activeLobbyTab; // 0: Matchmaking, 1: History
  final int roomMaxPlayers;
  final bool isHost;
  final List<BattleRoomParticipant> roomPlayers;
  final List<Map<String, dynamic>> leaderboard;

  const BattleState({
    this.status = BattleStatus.idle,
    this.roomId,
    this.roomCode,
    this.universityCode,
    this.programSlug,
    this.currentSection,
    this.sections = const [],
    this.myPlayer,
    this.opponentPlayer,
    this.currentQuestion,
    this.currentQuestionIndex = 0,
    this.totalQuestions = 10,
    this.timeRemainingSeconds = 15,
    this.selectedOptionId,
    this.opponentSelectedOptionId,
    this.correctOptionId,
    this.showRoundResult = false,
    this.queueWaitingMessage,
    this.errorMessage,
    this.isVictory = false,
    this.isDraw = false,
    this.universities = const [],
    this.selectedUniversity,
    this.selectedProgram,
    this.matchHistory = const [],
    this.matchSummary,
    this.isLoadingHistory = false,
    this.activeLobbyTab = 0,
    this.roomMaxPlayers = 2,
    this.isHost = false,
    this.roomPlayers = const [],
    this.leaderboard = const [],
  });

  BattleState copyWith({
    BattleStatus? status,
    String? roomId,
    String? roomCode,
    String? universityCode,
    String? programSlug,
    String? currentSection,
    List<String>? sections,
    BattlePlayer? myPlayer,
    BattlePlayer? opponentPlayer,
    Question? currentQuestion,
    int? currentQuestionIndex,
    int? totalQuestions,
    int? timeRemainingSeconds,
    String? selectedOptionId,
    bool clearSelectedOptionId = false,
    String? opponentSelectedOptionId,
    bool clearOpponentSelectedOptionId = false,
    String? correctOptionId,
    bool clearCorrectOptionId = false,
    bool? showRoundResult,
    String? queueWaitingMessage,
    String? errorMessage,
    bool? isVictory,
    bool? isDraw,
    List<DuelUniversity>? universities,
    DuelUniversity? selectedUniversity,
    DuelProgram? selectedProgram,
    List<BattleHistoryItem>? matchHistory,
    BattleSummary? matchSummary,
    bool? isLoadingHistory,
    int? activeLobbyTab,
    int? roomMaxPlayers,
    bool? isHost,
    List<BattleRoomParticipant>? roomPlayers,
    List<Map<String, dynamic>>? leaderboard,
  }) {
    return BattleState(
      status: status ?? this.status,
      roomId: roomId ?? this.roomId,
      roomCode: roomCode ?? this.roomCode,
      universityCode: universityCode ?? this.universityCode,
      programSlug: programSlug ?? this.programSlug,
      currentSection: currentSection ?? this.currentSection,
      sections: sections ?? this.sections,
      myPlayer: myPlayer ?? this.myPlayer,
      opponentPlayer: opponentPlayer ?? this.opponentPlayer,
      currentQuestion: currentQuestion ?? this.currentQuestion,
      currentQuestionIndex: currentQuestionIndex ?? this.currentQuestionIndex,
      totalQuestions: totalQuestions ?? this.totalQuestions,
      timeRemainingSeconds: timeRemainingSeconds ?? this.timeRemainingSeconds,
      selectedOptionId: clearSelectedOptionId ? null : (selectedOptionId ?? this.selectedOptionId),
      opponentSelectedOptionId: clearOpponentSelectedOptionId ? null : (opponentSelectedOptionId ?? this.opponentSelectedOptionId),
      correctOptionId: clearCorrectOptionId ? null : (correctOptionId ?? this.correctOptionId),
      showRoundResult: showRoundResult ?? this.showRoundResult,
      queueWaitingMessage: queueWaitingMessage ?? this.queueWaitingMessage,
      errorMessage: errorMessage ?? this.errorMessage,
      isVictory: isVictory ?? this.isVictory,
      isDraw: isDraw ?? this.isDraw,
      universities: universities ?? this.universities,
      selectedUniversity: selectedUniversity ?? this.selectedUniversity,
      selectedProgram: selectedProgram ?? this.selectedProgram,
      matchHistory: matchHistory ?? this.matchHistory,
      matchSummary: matchSummary ?? this.matchSummary,
      isLoadingHistory: isLoadingHistory ?? this.isLoadingHistory,
      activeLobbyTab: activeLobbyTab ?? this.activeLobbyTab,
      roomMaxPlayers: roomMaxPlayers ?? this.roomMaxPlayers,
      isHost: isHost ?? this.isHost,
      roomPlayers: roomPlayers ?? this.roomPlayers,
      leaderboard: leaderboard ?? this.leaderboard,
    );
  }
}

/// Real-Time WebSocket Battle Controller
/// Directly interfaces with Prep404 WebSocket Battle Gateway.
/// The server owns rounds, keys and scores; this class only shows them.
class BattleController extends ChangeNotifier {
  BattleState _state = const BattleState();
  BattleState get state => _state;
  @visibleForTesting
  set state(BattleState value) {
    _state = value;
    notifyListeners();
  }

  WebSocketChannel? _wsChannel;
  StreamSubscription? _wsSubscription;
  Timer? _searchTimer;
  Timer? _roundTimer;
  int _session = 0;
  bool _isDisposed = false;

  final BattleSocketConnector _connect;
  final String? Function() _accessToken;
  final String Function() _userId;
  String get _currentUserId => _userId();

  String get _apiBaseUrl => AppConfig.apiBaseUrl;

  BattleController({
    BattleSocketConnector? connect,
    String? Function()? accessToken,
    String Function()? userId,
  })  : _connect = connect ??
            ((uri, protocols) =>
                WebSocketChannel.connect(uri, protocols: protocols)),
        _accessToken =
            accessToken ?? (() => SupabaseService().currentAccessToken),
        _userId = userId ?? (() => SupabaseService().currentUser?.id ?? '') {
    loadUniversityPrograms();
    loadBattleHistory();
  }

  void switchLobbyTab(int tab) {
    _state = _state.copyWith(activeLobbyTab: tab);
    if (tab == 1) {
      loadBattleHistory();
    }
    notifyListeners();
  }

  Future<void> loadBattleHistory() async {
    final uid = _currentUserId.isNotEmpty
        ? _currentUserId
        : (CacheService().loadProfile()?.id ?? '');
    if (uid.isEmpty) return;

    _state = _state.copyWith(isLoadingHistory: true);
    notifyListeners();

    try {
      final token = SupabaseService().currentAccessToken ??
          CacheService().read<String>('auth_token');
      final headers = <String, String>{
        'Accept': 'application/json',
        if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
      };
      final res = await RenewingClient.once((http) => http.get(
            Uri.parse('$_apiBaseUrl/battle/history'),
            headers: headers,
          ));
      if (res.statusCode == 200) {
        final body = json.decode(res.body);
        if (body is Map<String, dynamic>) {
          final rawRating = body['rating'] is Map
              ? Map<String, dynamic>.from(body['rating'] as Map)
              : null;
          final summaryJson = body['summary'] is Map
              ? Map<String, dynamic>.from(body['summary'] as Map)
              : <String, dynamic>{
                  'totalBattles': (rawRating?['matches'] as num?)?.toInt() ?? 0,
                  'wins': (rawRating?['wins'] as num?)?.toInt() ?? 0,
                  'losses': ((rawRating?['matches'] as num?)?.toInt() ?? 0) -
                      ((rawRating?['wins'] as num?)?.toInt() ?? 0),
                  'draws': 0,
                  'winRate': ((rawRating?['matches'] as num?)?.toInt() ?? 0) > 0
                      ? ((((rawRating?['wins'] as num?)?.toInt() ?? 0) * 100) /
                              ((rawRating?['matches'] as num?)?.toInt() ?? 1))
                          .round()
                      : 0,
                };
          final rawHistory =
              (body['history'] as List? ?? body['matches'] as List? ?? []);
          final historyList = rawHistory
              .whereType<Map>()
              .map((item) =>
                  BattleHistoryItem.fromJson(Map<String, dynamic>.from(item)))
              .toList();
          _state = _state.copyWith(
            matchSummary: BattleSummary.fromJson(summaryJson),
            matchHistory: historyList,
            isLoadingHistory: false,
          );
          notifyListeners();
          return;
        }
      }
    } catch (e) {
      debugPrint('[BattleController] Error loading battle history: $e');
    }
    _state = _state.copyWith(isLoadingHistory: false);
    notifyListeners();
  }

  @override
  void notifyListeners() {
    if (!_isDisposed) {
      super.notifyListeners();
    }
  }

  /// The first of the learner's own targets that has a battle format, or null
  /// (an open battle) when none does. Never someone else's university.
  static DuelUniversity? universityForTargets(
      List<DuelUniversity> universities, Iterable<String> targets) {
    for (final target in targets) {
      var code = target.trim().toUpperCase();
      if (code == 'BRAC') code = 'BRACU';
      for (final uni in universities) {
        if (uni.code.toUpperCase() == code) return uni;
      }
    }
    return null;
  }

  /// Fetches all universities and program patterns from PostgreSQL
  Future<void> loadUniversityPrograms() async {
    try {
      final response = await RenewingClient.once((http) => http.get(
            Uri.parse('$_apiBaseUrl/battle/formats'),
            headers: {
              'X-Prep404-App-Client': AppConfig.appClientHeader,
              'Accept': 'application/json',
            },
          ));
      if (response.statusCode == 200) {
        final body = json.decode(response.body);
        final rawList = body is Map<String, dynamic>
            ? (body['institutions'] ?? body['data'])
            : null;
        if (rawList is List) {
          final list = rawList
              .whereType<Map>()
              .map((u) => DuelUniversity.fromJson(Map<String, dynamic>.from(u)))
              .toList();
          DuelUniversity? defUni;
          DuelProgram? defProg;
          if (list.isNotEmpty) {
            defUni = universityForTargets(list,
                CacheService().loadProfile()?.targetSelections.keys ?? const []);
            if (defUni != null && defUni.programs.isNotEmpty) {
              defProg = defUni.programs.first;
            }
          }
          _state = _state.copyWith(
            universities: list,
            selectedUniversity: defUni,
            selectedProgram: defProg,
          );
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint('[BattleController] Error loading university programs: $e');
    }
  }

  void selectUniversity(DuelUniversity uni) {
    DuelProgram? firstProg = uni.programs.isNotEmpty ? uni.programs.first : null;
    _state = _state.copyWith(
      selectedUniversity: uni,
      selectedProgram: firstProg,
    );
    notifyListeners();
  }

  void selectProgram(DuelProgram prog) {
    _state = _state.copyWith(selectedProgram: prog);
    notifyListeners();
  }

  /// Friendly text for the server's error codes.
  static String messageForError(String? code) => switch (code) {
        'already_playing' =>
          'You are already in a battle or a queue. Finish it, or wait a few minutes and try again.',
        'room_not_found' =>
          'No open room has that code. Check it with your friend and try again.',
        'room_full' => 'That room is already full.',
        'need_two_players' => 'At least 2 players are needed to start.',
        'not_enough_questions' =>
          'There are not enough questions for this track yet. Please pick another one.',
        'unknown_format' =>
          'This track is not available for battles right now. Please pick another one.',
        'shutting_down' =>
          'Battles are paused for a short update. Please try again in a few minutes.',
        'match_not_saved' =>
          'The battle ended, but the result could not be saved.',
        _ => 'Something went wrong with this battle. Please try again.',
      };

  static const searchLimit = Duration(seconds: 60);
  static const nobodyFound =
      'Nobody else is looking for a battle right now. Try again later, or make a room and share its code with a friend.';

  static const _connectionMessage =
      'We could not reach the battle server. Check your connection and try again.';

  void _fail(String message) {
    _closeWebSocket();
    _state = _state.copyWith(status: BattleStatus.error, errorMessage: message);
    notifyListeners();
  }

  /// Starts a clean battle state, keeping only what the lobby has loaded.
  BattleState _freshState(BattleStatus status) => BattleState(
        status: status,
        universities: _state.universities,
        selectedUniversity: _state.selectedUniversity,
        selectedProgram: _state.selectedProgram,
        universityCode: _state.selectedUniversity?.code,
        programSlug: _state.selectedProgram?.slug,
        matchHistory: _state.matchHistory,
        matchSummary: _state.matchSummary,
      );

  /// Connects with the access token as a subprotocol (browsers can't set
  /// headers on a WebSocket), then sends [command].
  Future<void> _openAndSend(Map<String, dynamic> command) async {
    _closeWebSocket();
    final session = _session;
    final token = _accessToken();
    if (token == null || token.isEmpty) {
      // After this frame, so callers always see the waiting state first.
      await Future<void>.value();
      if (session == _session && !_isDisposed) {
        _fail('Please sign in to play a battle.');
      }
      return;
    }
    try {
      final channel = _connect(
          Uri.parse(AppConfig.wsBattleUrl), ['prep404.bearer', token]);
      _wsChannel = channel;
      _wsSubscription = channel.stream.listen(
        _handleSocketMessage,
        onError: (Object err) {
          debugPrint('[BattleController] socket error: ${err.runtimeType}');
          _fail(_connectionMessage);
        },
        onDone: () => _fail(_state.status == BattleStatus.waitingInQueue
            ? _connectionMessage
            : 'The connection to this battle was lost.'),
      );
      await channel.ready.timeout(const Duration(seconds: 12));
      if (session == _session) _sendSocketMessage(command);
    } catch (e) {
      debugPrint('[BattleController] connect failed: ${e.runtimeType}');
      if (session == _session && !_isDisposed) _fail(_connectionMessage);
    }
  }

  BattlePlayer _me(String name) =>
      BattlePlayer(id: _currentUserId, name: name, avatarUrl: '');

  Map<String, dynamic> get _format {
    final code = _state.selectedProgram?.slug ?? '';
    return {if (code.isNotEmpty) 'format': code};
  }

  void joinQueue({String candidateName = 'You'}) {
    _state = _freshState(BattleStatus.waitingInQueue).copyWith(
      queueWaitingMessage: _state.selectedProgram == null
          ? 'Looking for another learner who is ready to play…'
          : 'Looking for another learner on the same track…',
      myPlayer: _me(candidateName),
    );
    notifyListeners();
    unawaited(_openAndSend({'type': 'QUEUE', ..._format}));
    _searchTimer = Timer(searchLimit, () {
      if (_state.status == BattleStatus.waitingInQueue) _fail(nobodyFound);
    });
  }

  void createPrivateRoom({String candidateName = 'You', int maxPlayers = 2}) {
    final capacity = maxPlayers.clamp(2, 8);
    _state = _freshState(BattleStatus.waitingInQueue).copyWith(
      queueWaitingMessage: 'Creating your room…',
      roomMaxPlayers: capacity,
      isHost: true,
      myPlayer: _me(candidateName),
    );
    notifyListeners();
    unawaited(_openAndSend(
        {'type': 'CREATE_ROOM', 'capacity': capacity, ..._format}));
  }

  void joinPrivateRoom({required String roomCode, String candidateName = 'You'}) {
    final pin = roomCode.trim();
    _state = _freshState(BattleStatus.waitingInQueue).copyWith(
      roomCode: pin,
      queueWaitingMessage: 'Joining room $pin…',
      myPlayer: _me(candidateName),
    );
    notifyListeners();
    if (!RegExp(r'^\d{6}$').hasMatch(pin)) {
      _fail('A room code is 6 digits. Check it with your friend and try again.');
      return;
    }
    unawaited(_openAndSend({'type': 'JOIN_ROOM', 'pin': pin}));
  }

  void hostStartRoom() {
    if (!_state.isHost || _state.roomPlayers.length < 2) return;
    _sendSocketMessage({'type': 'START_ROOM'});
  }

  /// Closing the socket is how a player leaves a queue, room or battle.
  void leaveRoom() => reset();

  void cancelMatchmaking() => reset();

  void reset() {
    _closeWebSocket();
    _state = _freshState(BattleStatus.idle);
    notifyListeners();
  }

  void submitAnswer(String optionId) {
    if (_state.myPlayer?.hasAnswered ?? true) return;
    if (_state.status != BattleStatus.questionActive) return;
    final option = int.tryParse(optionId);
    if (option == null) return;

    _state = _state.copyWith(
      selectedOptionId: optionId,
      myPlayer: _state.myPlayer?.copyWith(hasAnswered: true),
    );
    notifyListeners();

    _sendSocketMessage({
      'type': 'ANSWER',
      'round': _state.currentQuestionIndex - 1,
      'option': option,
    });
  }

  void _startRoundCountdown(int durationMs) {
    _roundTimer?.cancel();
    final clock = Stopwatch()..start();
    _roundTimer = Timer.periodic(const Duration(milliseconds: 250), (timer) {
      final left = ((durationMs - clock.elapsedMilliseconds) / 1000).ceil();
      final seconds = left < 0 ? 0 : left;
      if (seconds == 0) timer.cancel();
      if (seconds == _state.timeRemainingSeconds) return;
      _state = _state.copyWith(timeRemainingSeconds: seconds);
      notifyListeners();
    });
  }

  /// Everyone's score after the last round, for the points won in this one.
  Map<String, int> _lastScores = const {};

  /// The opponent shown on screen: whoever is ahead among the other players.
  BattlePlayer? _opponentFrom(Map<String, int> scores, {bool answered = false}) {
    final current = _state.opponentPlayer;
    final others = scores.entries.where((e) => e.key != _state.myPlayer?.id);
    if (others.isEmpty) return current;
    final top = others.reduce((a, b) => b.value > a.value ? b : a);
    return BattlePlayer(
      id: top.key,
      name: others.length > 1 ? 'Top opponent' : 'Opponent',
      college: '',
      avatarUrl: '',
      score: top.value,
      hasAnswered: answered,
      roundPoints: top.value - (_lastScores[top.key] ?? 0),
    );
  }

  static Map<String, int> _scores(dynamic raw) => raw is Map
      ? {
          for (final e in raw.entries)
            if (e.value is num) e.key.toString(): (e.value as num).toInt(),
        }
      : const {};

  void _handleSocketMessage(dynamic raw) {
    try {
      final msg = json.decode(raw.toString()) as Map<String, dynamic>;
      final me = _state.myPlayer;
      final ids = (msg['players'] as List? ?? const [])
          .map((id) => id.toString())
          .toList();

      switch (msg['type']) {
        case 'QUEUED':
          _state = _state.copyWith(status: BattleStatus.waitingInQueue);

        case 'ROOM_CREATED':
          _state = _state.copyWith(
            status: BattleStatus.roomCreated,
            roomCode: msg['pin']?.toString(),
            roomMaxPlayers: (msg['capacity'] as num?)?.toInt(),
            isHost: true,
            roomPlayers: [
              BattleRoomParticipant(
                  id: me?.id ?? '', name: me?.name ?? 'You', isHost: true),
            ],
          );

        case 'ROOM_UPDATE':
          final hostId = msg['hostId']?.toString();
          _state = _state.copyWith(
            status: BattleStatus.roomCreated,
            isHost: hostId == me?.id,
            roomPlayers: [
              for (final (i, id) in ids.indexed)
                BattleRoomParticipant(
                  id: id,
                  name: id == me?.id ? me!.name : 'Player ${i + 1}',
                  isHost: id == hostId,
                ),
            ],
          );

        case 'MATCH_FOUND':
          _lastScores = const {};
          _state = _state.copyWith(
            status: BattleStatus.readyCountdown,
            roomId: msg['matchId']?.toString(),
            totalQuestions: (msg['rounds'] as num?)?.toInt(),
            programSlug: msg['format']?.toString(),
            showRoundResult: false,
            opponentPlayer: _opponentFrom({for (final id in ids) id: 0}),
          );

        case 'ROUND_START':
          final round = (msg['round'] as num?)?.toInt() ?? 0;
          final durationMs = (msg['durationMs'] as num?)?.toInt() ?? 15000;
          final question =
              Map<String, dynamic>.from(msg['question'] as Map? ?? const {});
          _state = _state.copyWith(
            status: BattleStatus.questionActive,
            currentQuestion: Question.fromJson(
                {'id': '${_state.roomId}_$round', ...question}),
            currentQuestionIndex: round + 1,
            timeRemainingSeconds: (durationMs / 1000).ceil(),
            clearSelectedOptionId: true,
            clearOpponentSelectedOptionId: true,
            clearCorrectOptionId: true,
            showRoundResult: false,
            myPlayer: me?.copyWith(hasAnswered: false, roundPoints: 0),
            opponentPlayer: _state.opponentPlayer
                ?.copyWith(hasAnswered: false, roundPoints: 0),
          );
          _startRoundCountdown(durationMs);

        case 'OPPONENT_ANSWERED':
          if (msg['userId']?.toString() != _state.opponentPlayer?.id) return;
          _state = _state.copyWith(
            opponentPlayer: _state.opponentPlayer?.copyWith(hasAnswered: true),
          );

        case 'ROUND_RESULT':
          _roundTimer?.cancel();
          final scores = _scores(msg['scores']);
          final mine = scores[me?.id] ?? me?.score ?? 0;
          final correct = msg['correctOption'];
          _state = _state.copyWith(
            status: BattleStatus.roundSummary,
            showRoundResult: true,
            correctOptionId: correct?.toString(),
            clearCorrectOptionId: correct == null,
            myPlayer: me?.copyWith(
              score: mine,
              roundPoints: mine - me.score,
              hasAnswered: true,
            ),
            opponentPlayer: _opponentFrom(scores, answered: true),
          );
          _lastScores = scores;

        case 'MATCH_END':
          final scores = {
            for (final s in (msg['standings'] as List? ?? const []))
              if (s is Map)
                s['userId'].toString(): (s['score'] as num?)?.toInt() ?? 0,
          };
          final mine = scores[me?.id] ?? me?.score ?? 0;
          final opponent = _opponentFrom(scores, answered: true);
          final theirs = opponent?.score ?? 0;
          _closeWebSocket();
          _state = _state.copyWith(
            status: BattleStatus.finished,
            roomId: msg['matchId']?.toString(),
            isVictory: mine > theirs,
            isDraw: mine == theirs,
            myPlayer: me?.copyWith(score: mine),
            opponentPlayer: opponent,
          );
          loadBattleHistory();

        case 'ERROR':
          final code = msg['code']?.toString();
          if (code == 'need_two_players') return;
          _fail(messageForError(code));
          return;

        default:
          return;
      }
      notifyListeners();
    } catch (e) {
      debugPrint('[BattleController] unreadable socket message: ${e.runtimeType}');
    }
  }

  void _sendSocketMessage(Map<String, dynamic> data) {
    _wsChannel?.sink.add(json.encode(data));
  }

  void _closeWebSocket() {
    _session++;
    _searchTimer?.cancel();
    _roundTimer?.cancel();
    _wsSubscription?.cancel();
    _wsSubscription = null;
    _wsChannel?.sink.close();
    _wsChannel = null;
  }

  Future<void> reportOpponent({required String category, required String details}) async {
    final matchId = _state.roomId;
    final opponentId = _state.opponentPlayer?.id;
    final token = _accessToken() ?? CacheService().read<String>('auth_token');
    if (matchId == null || opponentId == null) {
      throw StateError('This battle is not available to report.');
    }
    if (token == null || token.isEmpty) {
      throw StateError('Please sign in to report a player.');
    }
    final note = details.trim();
    final response = await RenewingClient.once((http) => http.post(
          Uri.parse('$_apiBaseUrl/battle/reports'),
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
            'Accept': 'application/json',
          },
          body: json.encode({
            'matchId': matchId,
            'reportedId': opponentId,
            'reason': category,
            if (note.isNotEmpty) 'note': note,
          }),
        )).timeout(const Duration(seconds: 10));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Your report could not be sent. Please try again.');
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _closeWebSocket();
    super.dispose();
  }
}
