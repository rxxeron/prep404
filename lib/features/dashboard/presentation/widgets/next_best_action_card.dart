import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/services/fsrs_review_queue.dart';
import '../../../../core/services/fsrs_storage_service.dart';
import '../../../../core/theme/prep_motion.dart';
import '../../../../core/widgets/prep_bounce_tap.dart';
import '../../../analytics/presentation/screens/fsrs_review_session_screen.dart';

/// Home "Next best action" hero. Shows when spaced-review cards are due, so
/// the student gets one clear, short task before anything else. Renders
/// nothing when no cards are due (today's exam card is then the main action).
class NextBestActionCard extends StatefulWidget {
  final FsrsStorageService? storage;
  final DateTime Function()? clock;

  const NextBestActionCard({super.key, this.storage, this.clock});

  /// Rough review pace used for the "about N min" estimate.
  static const int secondsPerCard = 20;

  static int estimateMinutes(int cards) =>
      cards <= 0 ? 0 : ((cards * secondsPerCard) / 60).ceil();

  @override
  State<NextBestActionCard> createState() => _NextBestActionCardState();
}

class _NextBestActionCardState extends State<NextBestActionCard> {
  late final FsrsStorageService _storage =
      widget.storage ?? FsrsStorageService();
  List<String> _dueIds = const [];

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
    final due = FsrsReviewQueue.dueQuestionIds(_storage.allStates, now: now);
    setState(() => _dueIds = due);
  }

  Future<void> _start() async {
    if (_dueIds.isEmpty) return;
    HapticFeedback.lightImpact();
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            FsrsReviewSessionScreen(questionIds: List.unmodifiable(_dueIds)),
      ),
    );
    if (mounted) await _load();
  }

  @override
  Widget build(BuildContext context) {
    final count = _dueIds.length;
    final minutes = NextBestActionCard.estimateMinutes(count);

    return AnimatedSwitcher(
      duration: PrepMotion.of(context, PrepMotion.base),
      switchInCurve: PrepMotion.enter,
      switchOutCurve: PrepMotion.exit,
      transitionBuilder: (child, anim) => FadeTransition(
        opacity: anim,
        child: SizeTransition(sizeFactor: anim, child: child),
      ),
      child: count == 0
          ? const SizedBox.shrink(key: ValueKey('nba-empty'))
          : Padding(
              key: const ValueKey('nba-review'),
              padding: const EdgeInsets.only(bottom: 18),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: const Color(0xFF542747),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'NEXT BEST ACTION',
                      style: TextStyle(
                        color: Color(0xFFFFD166),
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.9,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$count ${count == 1 ? 'card is' : 'cards are'} due — about $minutes min',
                      style: const TextStyle(
                        color: Color(0xFFFFF3E6),
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Review your past mistakes now so they stick before your next exam.',
                      style: TextStyle(color: Color(0xFFFFF3E6), fontSize: 13),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: PrepBounceTap(
                        onTap: _start,
                        child: ElevatedButton.icon(
                          onPressed: _start,
                          icon: const Icon(Icons.bolt_rounded, size: 18),
                          label: Text('Start $minutes-min Review'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFFF7A36),
                            foregroundColor: Colors.white,
                            minimumSize: const Size.fromHeight(48),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            textStyle: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
