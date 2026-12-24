import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/study_circles_repository.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import '../../../battle/presentation/controllers/battle_controller.dart';
import '../../../battle/presentation/widgets/battle_arena_view.dart';
import '../../../../core/services/remote_config_service.dart';
import '../../../../core/widgets/feature_gate.dart';
import '../../../../core/widgets/page_width.dart';

String bandLabel(String band, bool bn) => switch (band) {
      'foundation' => bn ? 'ভিত্তি' : 'Foundation',
      'advanced' => bn ? 'অ্যাডভান্সড' : 'Advanced',
      _ => bn ? 'মূল' : 'Core',
    };

/// Study circles: join up to 3, see who's near your level, answer challenges.
class StudyCirclesScreen extends StatefulWidget {
  const StudyCirclesScreen({super.key, this.repository});
  final StudyCirclesRepository? repository;

  @override
  State<StudyCirclesScreen> createState() => _StudyCirclesScreenState();
}

class _StudyCirclesScreenState extends State<StudyCirclesScreen> {
  late final StudyCirclesRepository _repo = widget.repository ?? StudyCirclesRepository();
  CirclesOverview? _data;
  List<PeerChallenge> _challenges = const [];
  String? _error;
  String? _busyId;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    _load();
    // Challenges are live (about 85 s), so check for new ones while this screen is open.
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => _refreshChallenges());
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  int _challengeGen = 0;

  Future<void> _refreshChallenges() async {
    final gen = ++_challengeGen;
    try {
      final list = await _repo.fetchChallenges();
      if (mounted && gen == _challengeGen) {
        setState(() => _challenges = list);
      }
    } catch (_) {
      // Keep the last list; the next tick retries.
    }
  }

  Future<void> _load() async {
    final gen = ++_challengeGen;
    try {
      final results = await Future.wait([_repo.fetchCircles(), _repo.fetchChallenges()]);
      if (!mounted) return;
      setState(() {
        _data = results[0] as CirclesOverview;
        if (gen == _challengeGen) {
          _challenges = results[1] as List<PeerChallenge>;
        }
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _toggle(StudyCircle c) async {
    setState(() => _busyId = c.id);
    try {
      c.joined ? await _repo.leave(c.id) : await _repo.join(c.id);
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _respond(PeerChallenge ch, bool accept) async {
    try {
      final room = await _repo.respond(ch.id, accept: accept);
      if (!mounted) return;
      if (accept && room != null) {
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => CircleBattleScreen(joinRoomCode: room)));
      }
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) =>
      FeatureGate(feature: 'community', builder: _page);

  Widget _page(BuildContext context) {
    final s = AppStrings.of(context);
    final bn = s.isBangla;
    final colors = context.colors;
    final data = _data;
    final incoming = _challenges.where((c) => c.isOpenIncoming).toList();

    return Scaffold(
      appBar: AppBar(title: Text(bn ? 'স্টাডি সার্কেল' : 'Study circles')),
      body: PageWidth(child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            if (_error != null && data == null)
              _ErrorCard(message: _error!, onRetry: _load)
            else if (data == null)
              const PrepInlineSkeleton()
            else ...[
              if (_error != null) ...[
                _ErrorCard(message: _error!, onRetry: _load),
                const SizedBox(height: 12),
              ],
              _LevelCard(rating: data.myRating, band: data.myBand, bn: bn),
              if (incoming.isNotEmpty) ...[
                const SizedBox(height: 16),
                _SectionTitle(bn ? 'তোমাকে চ্যালেঞ্জ করেছে' : 'Challenges for you'),
                for (final ch in incoming)
                  _ChallengeTile(challenge: ch, bn: bn, onAccept: () => _respond(ch, true), onDecline: () => _respond(ch, false)),
              ],
              const SizedBox(height: 16),
              _SectionTitle(bn
                  ? 'আমার সার্কেল (${data.joined.length}/${data.maxCircles})'
                  : 'My circles (${data.joined.length}/${data.maxCircles})'),
              if (data.joined.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    bn ? 'একটি সার্কেলে যোগ দাও। তোমার লেভেলের বন্ধুদের সাথে সাপ্তাহিক লিডারবোর্ডে প্রতিযোগিতা করো।' : 'Join a circle to compete on a weekly leaderboard with learners at your level.',
                    style: TextStyle(color: colors.textSecondary),
                  ),
                ),
              for (final c in data.joined)
                _CircleTile(
                  circle: c,
                  bn: bn,
                  busy: _busyId == c.id,
                  onOpen: () async {
                    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => CircleDetailScreen(circleId: c.id, repository: _repo)));
                    _load();
                  },
                  onToggle: () => _toggle(c),
                ),
              if (data.suggested.isNotEmpty) ...[
                const SizedBox(height: 16),
                _SectionTitle(bn ? 'তোমার জন্য প্রস্তাবিত' : 'Suggested for your level'),
                for (final c in data.suggested) _CircleTile(circle: c, bn: bn, busy: _busyId == c.id, onToggle: () => _toggle(c)),
              ],
              if (data.others.isNotEmpty) ...[
                const SizedBox(height: 16),
                _SectionTitle(bn ? 'সব সার্কেল' : 'All circles'),
                for (final c in data.others) _CircleTile(circle: c, bn: bn, busy: _busyId == c.id, onToggle: () => _toggle(c)),
              ],
            ],
          ],
        ),
      )),
    );
  }
}

class CircleDetailScreen extends StatefulWidget {
  const CircleDetailScreen({super.key, required this.circleId, required this.repository});
  final String circleId;
  final StudyCirclesRepository repository;

  @override
  State<CircleDetailScreen> createState() => _CircleDetailScreenState();
}

class _CircleDetailScreenState extends State<CircleDetailScreen> {
  CircleDetail? _detail;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final d = await widget.repository.fetchCircle(widget.circleId);
      if (mounted) {
        setState(() {
          _detail = d;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _challenge(CirclePeer peer) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => CircleBattleScreen(
        onRoomCreated: (code) => widget.repository.sendChallenge(toUserId: peer.userId, circleId: widget.circleId, roomCode: code),
        opponentName: peer.name,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final bn = AppStrings.of(context).isBangla;
    final colors = context.colors;
    final d = _detail;
    return Scaffold(
      appBar: AppBar(title: Text(d?.circle.displayName(bn) ?? (bn ? 'সার্কেল' : 'Circle'))),
      body: PageWidth(child: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            if (d == null && _error != null)
              _ErrorCard(message: _error!, onRetry: _load)
            else if (d == null)
              const PrepInlineSkeleton()
            else ...[
              Text(
                bn ? '${d.circle.memberCount} জন সদস্য · ${bandLabel(d.circle.levelBand, bn)}' : '${d.circle.memberCount} members · ${bandLabel(d.circle.levelBand, bn)}',
                style: TextStyle(color: colors.textSecondary),
              ),
              const SizedBox(height: 16),
              _SectionTitle(bn ? 'তোমার লেভেলের কাছাকাছি' : 'Near your level'),
              if (d.peers.isEmpty)
                Text(bn ? 'এখন কেউ নেই। পরে আবার দেখো।' : 'No one near your level is active right now. Check back later.',
                    style: TextStyle(color: colors.textSecondary)),
              for (final p in d.peers)
                Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    minVerticalPadding: 12,
                    leading: CircleAvatar(backgroundColor: colors.deepPlum, child: Text(p.name.characters.first, style: const TextStyle(color: Colors.white))),
                    title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text('${p.rating} · ${bandLabel(p.band, bn)}'),
                    trailing: FilledButton(
                      style: FilledButton.styleFrom(backgroundColor: colors.primary, minimumSize: const Size(48, 48)),
                      onPressed: () => _challenge(p),
                      child: Text(bn ? '১v১' : '1v1'),
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              _SectionTitle(bn ? 'এই সপ্তাহের লিডারবোর্ড' : 'This week’s leaderboard'),
              Text(bn ? 'শনিবার থেকে সঠিক উত্তর গণনা হয়' : 'Correct answers since Saturday',
                  style: TextStyle(color: colors.textSecondary, fontSize: 12)),
              const SizedBox(height: 8),
              for (final r in d.leaderboard) _LeaderRow(row: r),
              if (d.me != null && !d.leaderboard.any((r) => r.isMe)) ...[
                const Divider(),
                _LeaderRow(row: d.me!),
              ],
              const SizedBox(height: 24),
              OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                onPressed: () async {
                  try {
                    await widget.repository.leave(widget.circleId);
                    if (context.mounted) Navigator.of(context).pop();
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(e.toString())),
                      );
                    }
                  }
                },
                child: Text(bn ? 'সার্কেল ছেড়ে দাও' : 'Leave circle'),
              ),
            ],
          ],
        ),
      )),
    );
  }
}

/// Hosts a private 1v1 room on battle-service.
/// Challenger: creates the room and reports its code once (onRoomCreated).
/// Opponent: joins the given room code.
class CircleBattleScreen extends StatefulWidget {
  const CircleBattleScreen({super.key, this.onRoomCreated, this.joinRoomCode, this.opponentName});
  final Future<void> Function(String roomCode)? onRoomCreated;
  final String? joinRoomCode;
  final String? opponentName;

  @override
  State<CircleBattleScreen> createState() => _CircleBattleScreenState();
}

class _CircleBattleScreenState extends State<CircleBattleScreen> {
  final BattleController _controller = BattleController();
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onChange);
    // The notice takes the place of the arena: nobody is challenged behind it.
    if (!RemoteConfigService().isFeatureEnabled('battles')) return;
    if (widget.joinRoomCode != null) {
      _controller.joinPrivateRoom(roomCode: widget.joinRoomCode!);
    } else {
      _controller.createPrivateRoom(maxPlayers: 2);
    }
  }

  Future<void> _onChange() async {
    final code = _controller.state.roomCode;
    if (_sent || code == null || widget.onRoomCreated == null) return;
    _sent = true;
    try {
      await widget.onRoomCreated!(code);
      if (mounted) {
        final bn = AppStrings.of(context).isBangla;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          duration: const Duration(seconds: 6),
          content: Text(bn
              ? '${widget.opponentName ?? ''}-কে চ্যালেঞ্জ পাঠানো হয়েছে। এখানে থাকো, সে যোগ দিলে ব্যাটল শুরু করো।'
              : 'Challenge sent to ${widget.opponentName ?? 'your peer'}. Stay here, then start the battle once they join.'),
        ));
      }
    } catch (e) {
      // Do not automatically retry for the same room code after failure.
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onChange);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bn = AppStrings.of(context).isBangla;
    return Scaffold(
      appBar: AppBar(title: Text(bn ? 'সার্কেল ব্যাটল' : 'Circle 1v1')),
      body: FeatureGate(
        feature: 'battles',
        builder: (_) => BattleArenaView(controller: _controller),
      ),
    );
  }
}

// ---- small widgets ---------------------------------------------------------

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.colors.textPrimary)),
      );
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.rating, required this.band, required this.bn});
  final int rating;
  final String band;
  final bool bn;
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: colors.deepPlum, borderRadius: BorderRadius.circular(18)),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(bn ? 'তোমার লেভেল' : 'Your level', style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 4),
            Text(bandLabel(band, bn), style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(bn ? 'ব্যাটল রেটিং থেকে হিসাব করা' : 'Based on your battle rating',
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
          ]),
        ),
        Text('$rating', style: TextStyle(color: colors.accentSunshine, fontSize: 28, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}

class _CircleTile extends StatelessWidget {
  const _CircleTile({required this.circle, required this.bn, required this.busy, required this.onToggle, this.onOpen});
  final StudyCircle circle;
  final bool bn;
  final bool busy;
  final VoidCallback onToggle;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        minVerticalPadding: 12,
        onTap: onOpen,
        title: Text(circle.displayName(bn), style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text(
          bn ? '${circle.memberCount} জন সদস্য · ${bandLabel(circle.levelBand, bn)}' : '${circle.memberCount} members · ${bandLabel(circle.levelBand, bn)}',
        ),
        trailing: circle.joined
            ? Icon(Icons.chevron_right, color: colors.textSecondary)
            : FilledButton(
                style: FilledButton.styleFrom(backgroundColor: colors.primary, minimumSize: const Size(64, 48)),
                onPressed: busy ? null : onToggle,
                child: Text(bn ? 'যোগ দাও' : 'Join'),
              ),
      ),
    );
  }
}

class _ChallengeTile extends StatefulWidget {
  const _ChallengeTile({required this.challenge, required this.bn, required this.onAccept, required this.onDecline});
  final PeerChallenge challenge;
  final bool bn;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  @override
  State<_ChallengeTile> createState() => _ChallengeTileState();
}

class _ChallengeTileState extends State<_ChallengeTile> {
  Timer? _tick;
  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.challenge;
    final bn = widget.bn;
    final colors = context.colors;
    final secs = c.expiresAt?.difference(DateTime.now()).inSeconds;
    if (secs != null && secs <= 0) return const SizedBox.shrink();
    return Card(
      color: colors.cream,
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(bn ? '${c.otherName} তোমাকে ১v১ চ্যালেঞ্জ করেছে' : '${c.otherName} challenged you to a 1v1',
              style: const TextStyle(fontWeight: FontWeight.w800, color: Color(0xFF2A1225))),
          Text('${c.circleName}${secs != null ? (bn ? ' · $secs সেকেন্ড বাকি' : ' · ${secs}s left to join') : ''}',
              style: const TextStyle(color: Color(0xFF6B5E66), fontSize: 12)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: colors.primary, minimumSize: const Size.fromHeight(48)),
                onPressed: widget.onAccept,
                child: Text(bn ? 'খেলি' : 'Accept'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                onPressed: widget.onDecline,
                child: Text(bn ? 'এখন না' : 'Not now'),
              ),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _LeaderRow extends StatelessWidget {
  const _LeaderRow({required this.row});
  final LeaderboardRow row;
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: row.isMe ? colors.primary.withValues(alpha: 0.12) : colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: row.isMe ? colors.primary : colors.border),
      ),
      child: Row(children: [
        SizedBox(width: 32, child: Text('#${row.rank}', style: TextStyle(fontWeight: FontWeight.w800, color: row.rank <= 3 ? colors.primary : colors.textSecondary))),
        Expanded(child: Text(row.name, style: TextStyle(fontWeight: row.isMe ? FontWeight.w800 : FontWeight.w600, color: colors.textPrimary))),
        Text('${row.points}', style: TextStyle(fontWeight: FontWeight.w800, color: colors.textPrimary)),
      ]),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.message, required this.onRetry});
  final String message;
  final Future<void> Function() onRetry;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 60),
        child: Column(children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(style: FilledButton.styleFrom(minimumSize: const Size(120, 48)), onPressed: onRetry, child: const Text('Retry')),
        ]),
      );
}
