import 'package:flutter/material.dart';

import '../../../../core/services/fsrs_review_queue.dart';
import '../../../../core/services/fsrs_storage_service.dart';
import '../../../../core/theme/app_theme.dart';

/// "Due for review today (N)" banner for the Mistake Vault, driven by the
/// locally persisted FSRS-4.5 card states (see [FsrsStorageService]).
class FsrsDueReviewSection extends StatefulWidget {
  /// Opens a review session over [dueIds]; the section reloads when it completes.
  final Future<void> Function(List<String> dueIds) onStartReview;
  final FsrsStorageService? storage;
  final DateTime Function()? clock;

  const FsrsDueReviewSection({
    super.key,
    required this.onStartReview,
    this.storage,
    this.clock,
  });

  @override
  State<FsrsDueReviewSection> createState() => _FsrsDueReviewSectionState();
}

class _FsrsDueReviewSectionState extends State<FsrsDueReviewSection> {
  late final FsrsStorageService _storage =
      widget.storage ?? FsrsStorageService();
  bool _loading = true;
  List<String> _dueIds = const [];
  int _scheduledCount = 0;
  DateTime? _nextDue;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      await _storage.ensureInitialized();
    } catch (_) {}
    if (!mounted) return;
    final now = widget.clock?.call() ?? DateTime.now();
    final states = _storage.allStates;
    final due = FsrsReviewQueue.dueQuestionIds(states, now: now);
    DateTime? nextDue;
    var scheduled = 0;
    for (final state in states.values) {
      if (state.reps == 0) continue;
      scheduled++;
      final at = FsrsReviewQueue.dueAt(state);
      if (at.isAfter(now) && (nextDue == null || at.isBefore(nextDue))) {
        nextDue = at;
      }
    }
    setState(() {
      _dueIds = due;
      _scheduledCount = scheduled;
      _nextDue = nextDue;
      _loading = false;
    });
  }

  Future<void> _start() async {
    if (_dueIds.isEmpty) return;
    await widget.onStartReview(List.unmodifiable(_dueIds));
    if (mounted) await _load();
  }

  String _describeNextDue(DateTime now) {
    final next = _nextDue;
    if (next == null) return '';
    final diff = next.difference(now);
    if (diff.inHours < 1) return 'Next card due in under an hour.';
    if (diff.inHours < 24) return 'Next card due in ${diff.inHours}h.';
    final days = (diff.inHours / 24).ceil();
    return 'Next card due in $days ${days == 1 ? 'day' : 'days'}.';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final count = _dueIds.length;
    final now = widget.clock?.call() ?? DateTime.now();

    final String subtitle;
    if (_loading) {
      subtitle = 'Checking your spaced-repetition schedule...';
    } else if (count > 0) {
      subtitle =
          'FSRS-4.5 scheduled these mistakes for review now. Recall them before they fade.';
    } else if (_scheduledCount > 0) {
      subtitle =
          'All caught up. ${_describeNextDue(now)} $_scheduledCount card${_scheduledCount == 1 ? '' : 's'} scheduled.';
    } else {
      subtitle =
          'Questions you answer wrong in practice or exams are scheduled here with spaced repetition.';
    }

    return Container(
      key: const ValueKey('fsrs_due_review_section'),
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: count > 0
              ? colors.tangerine.withValues(alpha: 0.6)
              : colors.border,
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.event_repeat_rounded,
              color: count > 0 ? colors.tangerine : colors.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _loading
                      ? 'Due for review today'
                      : 'Due for review today ($count)',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: colors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11, color: colors.textSecondary),
                ),
              ],
            ),
          ),
          if (!_loading && count > 0) ...[
            const SizedBox(width: 8),
            ElevatedButton(
              key: const ValueKey('fsrs_start_review_button'),
              onPressed: _start,
              style: ElevatedButton.styleFrom(
                backgroundColor: colors.tangerine,
                foregroundColor: Colors.white,
              ),
              child: const Text('Review'),
            ),
          ],
        ],
      ),
    );
  }
}
