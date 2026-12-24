import '../utils/dhaka_time.dart';

/// Questions nobody can practise or review for now, because an exam that uses
/// them is still open. The server counts them apart from the ones that are due.
class LockedQuestions {
  final int count;

  /// When the first of them come back, as '14 Jan, 8:06 PM'.
  final String? opens;

  const LockedQuestions(this.count, [this.opens]);

  static const none = LockedQuestions(0);

  /// `locked` in the answers of /me/vault, /me/vault/summary and
  /// /me/review/due. Older servers don't send it.
  factory LockedQuestions.fromJson(Object? json) => json is Map
      ? LockedQuestions(
          ((json['questions'] ?? json['cards']) as num?)?.toInt() ?? 0,
          DhakaTime.label(json['until']))
      : none;
}
