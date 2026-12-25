/// Exam times are Bangladesh times (UTC+6, no daylight saving), whatever time
/// zone the learner's device is set to.
class DhakaTime {
  const DhakaTime._();

  /// Dhaka wall-clock time, held in a UTC [DateTime] so that arithmetic is
  /// never affected by the device's own zone.
  static DateTime now([DateTime? instant]) =>
      (instant ?? DateTime.now()).toUtc().add(const Duration(hours: 6));

  /// '24 Dec, 8:00 PM' for a server time, or null when it can't be read.
  static String? label(Object? iso) {
    final at = DateTime.tryParse(iso?.toString() ?? '');
    if (at == null) return null;
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final t = now(at);
    final hour = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final minute = t.minute.toString().padLeft(2, '0');
    return '${t.day} ${months[t.month - 1]}, $hour:$minute ${t.hour < 12 ? 'AM' : 'PM'}';
  }

  /// '15 Feb' for a day written as `2027-02-15`, in English or Bangla.
  static String day(String key, {bool bangla = false}) {
    final d = DateTime.parse(key);
    final months = (bangla
            ? 'জানু,ফেব্রু,মার্চ,এপ্রিল,মে,জুন,জুলাই,আগস্ট,সেপ্টে,অক্টো,নভে,ডিসে'
            : 'Jan,Feb,Mar,Apr,May,Jun,Jul,Aug,Sep,Oct,Nov,Dec')
        .split(',');
    return '${d.day} ${months[d.month - 1]}';
  }

  static String dateKey([DateTime? instant]) =>
      now(instant).toIso8601String().substring(0, 10);

  /// 'Good morning', 'Good afternoon' or 'Good evening' for the learner's own
  /// clock, which is the one that matches the window they look out of.
  static String greeting([DateTime? local]) {
    final hour = (local ?? DateTime.now()).hour;
    if (hour >= 5 && hour < 12) return 'Good morning';
    if (hour >= 12 && hour < 17) return 'Good afternoon';
    return 'Good evening';
  }
}

enum DailySlotPhase { upcoming, live, closed }

/// The daily live slot, 10:00 AM to 10:00 PM in Dhaka.
class DailySlot {
  final DailySlotPhase phase;

  /// Time until it opens (upcoming), closes (live) or opens again (closed).
  final Duration remaining;

  const DailySlot(this.phase, this.remaining);

  factory DailySlot.at([DateTime? instant]) {
    final now = DhakaTime.now(instant);
    final start = DateTime.utc(now.year, now.month, now.day, 10);
    final end = DateTime.utc(now.year, now.month, now.day, 22);
    if (now.isBefore(start)) {
      return DailySlot(DailySlotPhase.upcoming, start.difference(now));
    }
    if (now.isBefore(end)) {
      return DailySlot(DailySlotPhase.live, end.difference(now));
    }
    return DailySlot(DailySlotPhase.closed,
        start.add(const Duration(days: 1)).difference(now));
  }

  String get clock {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(remaining.inHours)}:${two(remaining.inMinutes % 60)}:${two(remaining.inSeconds % 60)}';
  }
}
