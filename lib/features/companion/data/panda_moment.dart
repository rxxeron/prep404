import '../../../core/repositories/app_bootstrap_repository.dart';
import '../../../core/services/cache_service.dart';
import '../../../core/utils/dhaka_time.dart';
import 'companion.dart';
import 'panda_time.dart';

/// A moment in studying that the panda answers to. What it does is a reaction
/// in its content on the server; [en] and [bn] are what it says.
///
/// The public app-config key `panda.moments` changes the words or turns one off
/// without a release: `{"late_night": {"en": "…", "bn": "…"}, "exam_soon": false}`.
enum PandaMoment {
  welcomeBack('welcome_back', 'You’re back! Let’s start with something small.',
      'তুমি ফিরেছ! চলো ছোট কিছু দিয়ে শুরু করি।'),
  examSoon('exam_soon', 'Today’s test opens at 10 AM. You are ready!',
      'আজকের পরীক্ষা সকাল ১০টায় শুরু। তুমি তৈরি!'),
  lateNight('late_night', 'It’s late. Sleep helps you remember.',
      'রাত হয়েছে। ঘুমালে পড়া মনে থাকে।'),
  streakSaved('streak_saved', 'Phew, your streak is safe for today!',
      'যাক, আজকের স্ট্রিকটা বেঁচে গেল!'),
  sessionDone('session_done', '', ''),
  examDone('exam_done', '', '');

  const PandaMoment(this.id, this._en, this._bn);
  final String id;
  final String _en;
  final String _bn;

  static const _awayDays = 3;
  static const _lastHomeKey = 'companion_last_home';

  PandaAct get act => PandaAct.react(id);

  Object? get _setting {
    final all = AppBootstrapRepository().pandaMoments;
    return all is Map ? all[id] : null;
  }

  bool get isOn => Companion.isOn && _setting != false;

  String get en => _words('en') ?? _en;
  String get bn => _words('bn') ?? _words('en') ?? _bn;

  String? _words(String language) {
    final own = _setting;
    final text = own is Map ? own[language] : null;
    if (text is! String || text.trim().isEmpty || text.length > 140)
      return null;
    return text.trim();
  }

  /// When it says to go to sleep.
  static bool get isLate => _isLate(PandaTime.clock);

  static bool _isLate(DateTime t) => t.hour >= 23 || t.hour < 4;

  static String _day(DateTime t) => t.toIso8601String().substring(0, 10);

  /// What it has to say on Home, each at most once a day. Asking marks it as
  /// said, and today as a day the learner was here.
  static PandaMoment? forHome({
    required int streak,
    required bool activeToday,
    required bool hasDailyTest,
  }) {
    final now = PandaTime.clock;
    final last =
        DateTime.tryParse(CacheService().read<String>(_lastHomeKey) ?? '');
    final today = DateTime.utc(now.year, now.month, now.day);
    CacheService().write(_lastHomeKey, _day(today));
    // With a streak they were studying, only not on this device.
    final away = last != null &&
        streak == 0 &&
        !activeToday &&
        today
                .difference(DateTime.utc(last.year, last.month, last.day))
                .inDays >=
            _awayDays;
    final slot = DailySlot.at(now);
    final soon = hasDailyTest &&
        slot.phase == DailySlotPhase.upcoming &&
        slot.remaining <= const Duration(hours: 1);
    for (final (moment, isNow) in [
      (welcomeBack, away),
      (examSoon, soon),
      (lateNight, _isLate(now)),
    ]) {
      // One night has two dates, so it is counted from noon.
      final day = _day(
          moment == lateNight ? now.subtract(const Duration(hours: 12)) : now);
      if (isNow && moment.isOn && Companion.firstTime(moment.id, day)) {
        return moment;
      }
    }
    return null;
  }

  /// Whether what it said on Home is still true.
  bool stillFits({required bool activeToday}) => switch (this) {
        welcomeBack => !activeToday,
        examSoon =>
          DailySlot.at(PandaTime.clock).phase == DailySlotPhase.upcoming,
        lateNight => _isLate(PandaTime.clock),
        _ => false,
      };

  /// Studied before this session, so the next one does not save the streak.
  static void studied(String day) => Companion.firstTime('streak', day);

  /// After a practice session. [first] is for the day's first one.
  static PandaMoment? afterSession({required int streak, required bool first}) {
    final now = PandaTime.clock;
    final saved = first && streak >= 2 && now.hour >= 20;
    for (final (moment, isNow) in [
      (streakSaved, saved),
      (lateNight, _isLate(now)),
      (sessionDone, true),
    ]) {
      if (isNow && moment.isOn) return moment;
    }
    return null;
  }
}
