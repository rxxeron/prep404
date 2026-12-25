import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../network/resilient_api_client.dart';
import '../services/supabase_service.dart';
import '../utils/latex_sanitizer.dart';

/// A question and its options in the other language.
typedef TranslatedText = ({String stem, List<String> options});

enum TranslationProblem {
  examRunning,
  limitReached,
  notGoodEnough,
  unavailable
}

/// Translates questions between Bangla and English, once per session each. The
/// server checks every translation and keeps it for the next learner.
///
/// The first one of a question can take a minute or two. The learner goes on
/// meanwhile, so what happens to each question is kept here and not in its card,
/// which is gone when it scrolls out of sight. Listeners hear every change.
class TranslationRepository extends ChangeNotifier {
  static TranslationRepository instance = TranslationRepository();

  /// For how long to ask whether it is ready.
  static const _patience = Duration(minutes: 5);
  static const _pause = Duration(seconds: 4);

  final ResilientApiClient _client;
  final Map<String, TranslatedText> _kept = {};

  /// Kept texts that are the question as it was written, not a translation.
  final Set<String> _written = {};

  /// Questions the learner is reading in the other language right now.
  final Set<String> _shown = {};
  final Set<String> _working = {};
  final Map<String, TranslationProblem> _problems = {};

  TranslationRepository({ResilientApiClient? client})
      : _client = client ?? ResilientApiClient();

  /// A question about a language is about its own words: in another language
  /// it is a different question.
  static bool isLanguageSubject(String subject) {
    final s = subject.toLowerCase();
    return s.contains('english') || s.contains('bangla') || s.contains('বাংলা');
  }

  static String _key(String stem, List<String> options) =>
      [stem, ...options].join('\u0000');

  /// The translation the learner chose to see, or null for the original.
  TranslatedText? shown(String stem, List<String> options) {
    final key = _key(stem, options);
    return _shown.contains(key) ? _kept[key] : null;
  }

  /// Whether the text in the other language is the question as it was
  /// written: most questions were in Bangla and are shown in English.
  bool isWritten(String stem, List<String> options) =>
      _written.contains(_key(stem, options));

  bool isWorking(String stem, List<String> options) =>
      _working.contains(_key(stem, options));

  /// Why the last try did not work.
  TranslationProblem? problem(String stem, List<String> options) =>
      _problems[_key(stem, options)];

  void hide(String stem, List<String> options) {
    _shown.remove(_key(stem, options));
    notifyListeners();
  }

  /// [to] is 'bn' or 'en'. When it is done [shown] has the translation, or
  /// [problem] the reason why not.
  Future<void> show(String stem, List<String> options,
      {required String to}) async {
    final key = _key(stem, options);
    if (_working.contains(key)) return;
    _problems.remove(key);
    if (!_kept.containsKey(key)) {
      _working.add(key);
      notifyListeners();
      final problem = await _fetch(key, stem, options, to);
      _working.remove(key);
      if (problem != null) {
        _problems[key] = problem;
        notifyListeners();
        return;
      }
    }
    _shown.add(key);
    notifyListeners();
  }

  Future<TranslationProblem?> _fetch(
      String key, String stem, List<String> options, String to) async {
    // With the marks around its formulas, so that they come back untouched.
    final body = jsonEncode({
      'to': to,
      'stem': LatexSanitizer.preprocessDocument(stem),
      'options': [
        for (final o in options) LatexSanitizer.preprocessDocument(o)
      ],
    });
    var started = false;
    var lost = 0;
    final watch = Stopwatch()..start();
    for (var i = 0; _pause * i < _patience && watch.elapsed < _patience; i++) {
      final token = SupabaseService().currentAccessToken;
      http.Response? res;
      try {
        res = await _client.postWithFallback('/api/v2/ai/translations',
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
            body: body,
            keepServerError: true,
            // The server answers within 20 seconds, if only with "not yet".
            timeout: const Duration(seconds: 35));
      } catch (_) {
        res = null;
      }
      switch (res?.statusCode) {
        case 200:
          return _keep(key, res!.body, options.length);
        case 202:
          started = true;
          lost = 0;
        case 409:
          return TranslationProblem.examRunning;
        case 429:
          return TranslationProblem.limitReached;
        case 422:
          return TranslationProblem.notGoodEnough;
        case null when started && ++lost <= 3:
          break; // the connection was lost, the work on the server goes on
        default:
          return TranslationProblem.unavailable;
      }
      await Future<void>.delayed(_pause);
    }
    return TranslationProblem.unavailable;
  }

  TranslationProblem? _keep(String key, String body, int options) {
    try {
      final j = jsonDecode(body) as Map<String, dynamic>;
      final translated = (j['options'] as List).cast<String>();
      if (translated.length != options) return TranslationProblem.notGoodEnough;
      _kept[key] = (stem: j['stem'] as String, options: translated);
      if (j['original'] == true) _written.add(key);
      return null;
    } catch (_) {
      return TranslationProblem.unavailable;
    }
  }
}
