import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../algorithms/fsrs.dart';
import 'fsrs_review_queue.dart';

/// Persists FSRS-4.5 spaced repetition card states per question ID in SharedPreferences.
class FsrsStorageService {
  static const String storageKey = 'fsrs_card_states_v1';

  static final FsrsStorageService _instance = FsrsStorageService._internal();
  factory FsrsStorageService() => _instance;
  FsrsStorageService._internal();

  /// Constructor for isolated unit tests.
  FsrsStorageService.testable({SharedPreferences? prefs}) : _prefs = prefs;

  SharedPreferences? _prefs;
  final Map<String, FSRSCardState> _states = {};
  bool _initialized = false;

  bool get isInitialized => _initialized;

  Future<void>? _initFuture;

  /// Loads persisted states once; safe to call from many places concurrently.
  Future<void> ensureInitialized() {
    if (_initialized) return Future.value();
    return _initFuture ??= init().whenComplete(() => _initFuture = null);
  }

  Future<void> init([SharedPreferences? overridePrefs]) async {
    if (overridePrefs != null) {
      _prefs = overridePrefs;
    } else {
      _prefs ??= await SharedPreferences.getInstance();
    }
    _states.clear();
    final raw = _prefs?.getString(storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          decoded.forEach((key, value) {
            if (key is String && value is Map) {
              _states[key] = FSRSCardState.fromJson(
                Map<String, dynamic>.from(value),
              );
            }
          });
        }
      } catch (_) {}
    }
    _initialized = true;
  }

  /// Returns the persisted FSRS state for [questionId], or a fresh initial state.
  FSRSCardState getCardState(String questionId) {
    return _states[questionId] ?? FSRSCardState.initial();
  }

  /// Saves the updated [FSRSCardState] for [questionId] in memory and SharedPreferences.
  Future<void> saveCardState(String questionId, FSRSCardState state) async {
    _states[questionId] = state;
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    final encoded = jsonEncode(
      _states.map((key, value) => MapEntry(key, value.toJson())),
    );
    await prefs.setString(storageKey, encoded);
  }

  Map<String, FSRSCardState> get allStates => Map.unmodifiable(_states);

  /// Applies an FSRS review with [rating] to [questionId] and persists the result.
  Future<FSRSCardState> recordReview(
    String questionId,
    FSRSRating rating, {
    DateTime? at,
    FSRSAlgorithm algorithm = const FSRSAlgorithm(),
  }) async {
    await ensureInitialized();
    final updated = algorithm.review(getCardState(questionId), rating, at);
    await saveCardState(questionId, updated);
    return updated;
  }

  /// Records a wrong answer for [questionId] as an FSRS "Again" review so it
  /// enters the Mistake Vault spaced-repetition queue.
  Future<FSRSCardState> recordMistake(String questionId, {DateTime? at}) =>
      recordReview(questionId, FSRSRating.again, at: at);

  /// Records wrong answers for several questions (e.g. after an exam).
  Future<void> recordMistakes(Iterable<String> questionIds,
      {DateTime? at}) async {
    for (final id in questionIds.toSet()) {
      if (id.isEmpty) continue;
      await recordMistake(id, at: at);
    }
  }

  /// Question ids whose FSRS cards are due at [now] (most overdue first).
  List<String> dueQuestionIds({DateTime? now}) =>
      FsrsReviewQueue.dueQuestionIds(_states, now: now);

  Future<void> clear() async {
    _states.clear();
    final prefs = _prefs ?? await SharedPreferences.getInstance();
    _prefs = prefs;
    await prefs.remove(storageKey);
  }
}
