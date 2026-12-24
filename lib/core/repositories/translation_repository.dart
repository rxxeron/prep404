import 'dart:convert';

import '../network/resilient_api_client.dart';
import '../services/supabase_service.dart';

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
class TranslationRepository {
  static TranslationRepository instance = TranslationRepository();

  final ResilientApiClient _client;
  final Map<String, TranslatedText> _kept = {};

  /// Questions the learner is reading in the other language right now.
  final Set<String> _shown = {};

  TranslationRepository({ResilientApiClient? client})
      : _client = client ?? ResilientApiClient();

  static bool isBangla(String text) => RegExp('[\u0980-\u09FF]').hasMatch(text);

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

  void hide(String stem, List<String> options) =>
      _shown.remove(_key(stem, options));

  /// null when it worked: [shown] has it from now on.
  Future<TranslationProblem?> show(String stem, List<String> options) async {
    final key = _key(stem, options);
    if (!_kept.containsKey(key)) {
      try {
        final token = SupabaseService().currentAccessToken;
        final res = await _client.postWithFallback('/api/v2/ai/translations',
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'to': isBangla(stem) ? 'en' : 'bn',
              'stem': stem,
              'options': options,
            }),
            keepServerError: true,
            // The first one of the day wakes the model.
            timeout: const Duration(seconds: 98));
        switch (res?.statusCode) {
          case 200:
            break;
          case 409:
            return TranslationProblem.examRunning;
          case 429:
            return TranslationProblem.limitReached;
          case 422:
            return TranslationProblem.notGoodEnough;
          default:
            return TranslationProblem.unavailable;
        }
        final j = jsonDecode(res!.body) as Map<String, dynamic>;
        final translated = (j['options'] as List).cast<String>();
        if (translated.length != options.length) {
          return TranslationProblem.notGoodEnough;
        }
        _kept[key] = (stem: j['stem'] as String, options: translated);
      } catch (_) {
        return TranslationProblem.unavailable;
      }
    }
    _shown.add(key);
    return null;
  }
}
