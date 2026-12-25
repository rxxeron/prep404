import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/theme/redesign_tokens.dart';
import '../../../core/widgets/redesign_components.dart';
import '../data/companion.dart';
import '../data/panda_game.dart';
import '../data/panda_look.dart';
import 'panda_frame.dart';
import 'panda_frame_api.dart';

/// One short game with the panda after a finished session: pick it, play it,
/// see the score, and back. Another one waits after the next session.
class PandaGameScreen extends StatefulWidget {
  const PandaGameScreen({super.key});

  /// True when a game was played, so this session has had its one.
  static Future<bool> open(BuildContext context) async =>
      await Navigator.of(context).push<bool>(
          MaterialPageRoute(builder: (_) => const PandaGameScreen())) ??
      false;

  @override
  State<PandaGameScreen> createState() => PandaGameScreenState();
}

@visibleForTesting
class PandaGameScreenState extends State<PandaGameScreen> {
  final GlobalKey _frameKey = GlobalKey();
  PandaSend? _send;
  Timer? _giveUp;
  Timer? _dark;
  bool _ready = false;
  bool _lost = false;

  PandaGame? _game;
  bool _started = false;
  int _score = 0;
  int? _final;
  bool _isBest = false;

  /// Copy me: what the panda does now, and whether it is the learner's turn.
  String? _shows;
  bool _myTurn = false;
  bool _slipped = false;

  @override
  void initState() {
    super.initState();
    _giveUp = Timer(const Duration(seconds: 25), _fail);
  }

  @override
  void dispose() {
    _giveUp?.cancel();
    _dark?.cancel();
    super.dispose();
  }

  void _fail() {
    if (mounted && _final == null) setState(() => _lost = true);
  }

  @visibleForTesting
  void onMessage(Map<String, dynamic> message) {
    if (_lost) return;
    switch (message['type']) {
      case 'ready':
        _giveUp?.cancel();
        _send?.call(const PandaDay.celebrating().toMessage());
        _send?.call(PandaLook.saved.value.toMessage());
        setState(() => _ready = true);
      case 'failed':
        _fail();
      case 'game':
        _onNews(PandaGameNews.read(message));
    }
  }

  void _onNews(PandaGameNews? news) {
    final game = _game;
    if (news == null || game == null || _final != null) return;
    setState(() {
      switch (news) {
        case GameStarted():
          _giveUp?.cancel();
          _started = true;
        case GameScored(:final score):
          _score = score;
          _myTurn = false;
        case GameShows(:final move):
          _myTurn = false;
          _light(move);
        case GameYourTurn():
          _slipped = false;
          _shows = null;
          _myTurn = true;
        case GameOver(:final score):
          _score = _final = score;
          _isBest = game.keep(score);
          _shows = null;
          _myTurn = false;
        case GameUnavailable():
          _lost = true;
        case GameMissed():
          _myTurn = false;
          _slipped = game == PandaGame.copy;
      }
    });
  }

  void _light(String move) {
    _shows = move;
    _dark?.cancel();
    // Off in between, so the same move twice shows as two.
    _dark = Timer(const Duration(milliseconds: 1000), () {
      if (mounted) setState(() => _shows = null);
    });
  }

  void _pick(PandaGame game) {
    setState(() => _game = game);
    // An older copy of the panda's page knows no games and stays silent.
    _giveUp = Timer(const Duration(seconds: 8), _fail);
    _send?.call({'type': 'game', 'id': game.id});
  }

  void _doMove(String move) {
    if (!_myTurn) return;
    _light(move);
    setState(() {});
    _send?.call({'type': 'game', 'move': move});
  }

  void _leave() => Navigator.of(context).pop(_started);

  String _name(PandaGame g) => switch (g) {
        PandaGame.catchBall => context.tr('Catch', 'বল খেলা'),
        PandaGame.seek => context.tr('Hide and seek', 'লুকোচুরি'),
        PandaGame.copy => context.tr('Copy me', 'আমার মতো করো'),
      };

  String _how(PandaGame g) => switch (g) {
        PandaGame.catchBall => context.tr(
            'Tap the ball to send it back. Three misses and it ends.',
            'বলে চাপ দিয়ে ফেরত পাঠাও। তিনবার মিস হলে শেষ।'),
        PandaGame.seek => context.tr(
            'Watch the bushes, then tap where it hides.',
            'ঝোপগুলো দেখো, তারপর যেখানে লুকিয়েছে সেখানে চাপ দাও।'),
        PandaGame.copy => context.tr(
            'Watch its moves, then repeat them in order.',
            'ওর কসরতগুলো দেখো, তারপর একই ক্রমে করো।'),
      };

  String _result(PandaGame g, int n) => switch (g) {
        PandaGame.catchBall =>
          context.tr('$n ${n == 1 ? 'catch' : 'catches'}', '$nবার ধরেছ'),
        PandaGame.seek => context.tr(
            'Found first time: $n of 5', 'প্রথমবারেই পেয়েছ: ৫ বারে $n বার'),
        PandaGame.copy =>
          context.tr('$n ${n == 1 ? 'round' : 'rounds'}', '$n রাউন্ড'),
      };

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final game = _game;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Scaffold(
        backgroundColor: c.bgPage,
        appBar: RedesignAppBar(
          title: game == null
              ? context.tr('A short game', 'ছোট্ট একটা খেলা')
              : _name(game),
          onBack: _leave,
        ),
        body: SafeArea(
          // One Flex for both, so turning the phone does not reload the panda.
          child: LayoutBuilder(builder: (context, box) {
            final beside = box.maxHeight < 480 && box.maxWidth > box.maxHeight;
            return Flex(
              direction: beside ? Axis.horizontal : Axis.vertical,
              children: [
                Expanded(
                  child: ColoredBox(
                    color: const Color(0xFFFBD9BD),
                    child: Stack(fit: StackFit.expand, children: [
                      if (!_lost && pandaFrameSupported)
                        PandaFrame(
                          key: _frameKey,
                          inRoom: true,
                          onOpen: (send) => _send = send,
                          onMessage: onMessage,
                        ),
                      if (!_lost && !_ready)
                        const Center(child: CircularProgressIndicator()),
                      if (_started && _final == null)
                        Positioned(
                          top: RedesignSpacing.s12,
                          right: RedesignSpacing.s12,
                          child: _scoreBadge(c),
                        ),
                    ]),
                  ),
                ),
                SizedBox(
                  width: beside ? 250 : null,
                  child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 560),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(RedesignSpacing.s16),
                        child: _panel(c),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _scoreBadge(RedesignColors c) => IgnorePointer(
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: RedesignSpacing.s16, vertical: RedesignSpacing.s8),
          decoration: BoxDecoration(
            color: c.surfaceCard,
            borderRadius: BorderRadius.circular(RedesignRadii.full),
          ),
          child: Text('$_score',
              semanticsLabel: context.tr('Score $_score', 'স্কোর $_score'),
              style: RedesignTypography.displayH2(c.textPrimary)),
        ),
      );

  Widget _panel(RedesignColors c) {
    final game = _game;
    final done = _final;
    if (_lost) {
      return _column([
        Text(
          context.tr('The game could not start this time.',
              'এবার খেলাটা চালু করা গেল না।'),
          textAlign: TextAlign.center,
          style: RedesignTypography.bodyRegular(c.textSecondary),
        ),
        RedesignButton(
            label: context.tr('Back', 'ফিরে যাও'), onPressed: _leave),
      ]);
    }
    if (game == null) {
      return _column([
        for (final g in PandaGame.values)
          RedesignButton(
            label: _name(g),
            variant: RedesignButtonVariant.secondary,
            onPressed: _ready ? () => _pick(g) : null,
          ),
      ]);
    }
    if (done != null) {
      return _column([
        Semantics(
          liveRegion: true,
          child: Text(_result(game, done),
              textAlign: TextAlign.center,
              style: RedesignTypography.displayH2(c.textPrimary)),
        ),
        Text(
          game.best == 0
              ? context.tr('Nice try! It was fun to play with you.',
                  'দারুণ চেষ্টা! তোমার সাথে খেলে মজা পেলাম।')
              : _isBest
                  ? context.tr('Your best so far!', 'এখন পর্যন্ত তোমার সেরা!')
                  : context.tr(
                      'Your best: ${game.best}', 'তোমার সেরা: ${game.best}'),
          textAlign: TextAlign.center,
          style: RedesignTypography.bodyRegular(c.textSecondary),
        ),
        Text(
          context.tr('Another game waits after your next session.',
              'পরের সেশনের পরে আবার খেলা হবে।'),
          textAlign: TextAlign.center,
          style: RedesignTypography.bodyCaption(c.textMuted),
        ),
        RedesignButton(label: context.tr('Done', 'শেষ'), onPressed: _leave),
      ]);
    }
    return _column([
      Text(
        game == PandaGame.copy && _myTurn
            ? context.tr('Your turn!', 'এবার তোমার পালা!')
            : _slipped
                ? context.tr('Almost! Watch once more.',
                    'প্রায় হয়ে গিয়েছিল! আরেকবার দেখো।')
                : _how(game),
        textAlign: TextAlign.center,
        style: RedesignTypography.bodyRegular(c.textPrimary),
      ),
      if (game == PandaGame.copy) _moves(c),
    ]);
  }

  Widget _column(List<Widget> children) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, w) in children.indexed) ...[
            if (i > 0) const SizedBox(height: RedesignSpacing.s12),
            w,
          ],
        ],
      );

  Widget _moves(RedesignColors c) {
    final moves = [
      (
        'leap',
        Icons.keyboard_double_arrow_up_rounded,
        context.tr('Jump', 'লাফ')
      ),
      (
        'duck',
        Icons.keyboard_double_arrow_down_rounded,
        context.tr('Duck', 'নিচু')
      ),
      ('highfive', Icons.back_hand_rounded, context.tr('Paw', 'হাত')),
      ('shake_no', Icons.sync_alt_rounded, context.tr('Shake', 'মাথা নাড়ো')),
    ];
    return Row(children: [
      for (final (i, (id, icon, label)) in moves.indexed) ...[
        if (i > 0) const SizedBox(width: RedesignSpacing.s8),
        Expanded(
          child: Semantics(
            button: true,
            enabled: _myTurn,
            child: Material(
              color: _shows == id ? c.actionPrimary : c.surfaceCard,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(RedesignRadii.lg),
                side: BorderSide(
                    color: _myTurn ? c.actionPrimary : c.borderDefault),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: _myTurn ? () => _doMove(id) : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      vertical: RedesignSpacing.s12,
                      horizontal: RedesignSpacing.s4),
                  child: Column(children: [
                    Icon(icon, size: 28, color: c.textPrimary),
                    const SizedBox(height: RedesignSpacing.s4),
                    Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: RedesignTypography.bodyCaption(c.textPrimary)),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ],
    ]);
  }
}
