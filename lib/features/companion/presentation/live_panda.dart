import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/localization/app_strings.dart';
import '../data/companion.dart';
import '../data/panda_look.dart';
import '../data/panda_time.dart';
import 'panda_still.dart';
import 'panda_frame.dart';
import 'panda_frame_api.dart';

/// The panda on Home. A still picture shows at once; the live 3D one takes over
/// when it is ready. If the live one is slow or cannot start, the picture stays,
/// and with no picture either, nothing is shown.
class LivePanda extends StatefulWidget {
  final PandaDay day;

  /// False while Home is behind another page, so it does not use the battery.
  final bool active;
  final double width;

  /// Done once when the panda is ready, and again for each new one.
  final PandaAct? act;

  /// Used instead of the panda's own reaction to a touch, also on the picture.
  final VoidCallback? onTap;

  /// Told when the live panda can be tapped, and when only a picture is left.
  final ValueChanged<bool>? onLive;

  /// Shown when neither the live panda nor its picture can be loaded.
  final Widget instead;

  const LivePanda({
    super.key,
    required this.day,
    this.active = true,
    this.width = 140,
    this.act,
    this.onTap,
    this.onLive,
    this.instead = const SizedBox.shrink(),
    this.startAfter = Duration.zero,
    this.time,
    this.onShown,
  });

  /// Building the panda is heavy work. A page that has to be usable at once
  /// shows the picture first and starts the live one this much later.
  final Duration startAfter;

  /// Morning, afternoon or night; null where the hour does not matter.
  final PandaTime? time;

  /// Whether there is a panda to see; without one, what is around it can go.
  final ValueChanged<bool>? onShown;

  double get height => width * 15 / 14;

  @override
  State<LivePanda> createState() => _LivePandaState();
}

class _LivePandaState extends State<LivePanda> with WidgetsBindingObserver {
  PandaSend? _send;
  Timer? _giveUp;
  bool _ready = false;
  bool _failed = Companion.preferStill;
  bool _calm = false;
  late bool _started = widget.startAfter == Duration.zero;
  Timer? _start;

  /// Pictures that could not be loaded.
  final Set<String> _missing = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    PandaLook.saved.addListener(_dress);
    if (!_started && pandaFrameSupported) {
      _start = Timer(widget.startAfter, () {
        if (mounted) setState(() => _started = true);
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(Companion.recheck());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _calm = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_calm) {
      // The live frame goes away; a later one has to get ready by itself.
      _giveUp?.cancel();
      _send = null;
      _ready = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onLive?.call(false);
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    PandaLook.saved.removeListener(_dress);
    _start?.cancel();
    _giveUp?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(LivePanda old) {
    super.didUpdateWidget(old);
    if (!_ready) return;
    if (old.day != widget.day) _send?.call(widget.day.toMessage());
    if (old.active != widget.active) _sendActive();
    if (old.time != widget.time) _sendTime();
    if (!identical(old.act, widget.act)) _sendAct();
  }

  void _dress() {
    _send?.call(PandaLook.saved.value.toMessage());
    if (!_ready || _failed) setState(() {});
  }

  bool _shown = true;
  PandaAct? _done;

  /// A new live frame gets the outfit back, but does not repeat the move.
  void _sendAct() {
    final again = identical(_done, widget.act);
    for (final message in widget.act?.messages ?? const []) {
      if (!again || message['type'] == 'wear') _send?.call(message);
    }
    _done = widget.act;
  }

  void _sendTime() {
    final time = widget.time;
    if (time != null) _send?.call({'type': 'time', 'id': time.name});
  }

  void _sendActive() => _send?.call({'type': 'pause', 'on': !widget.active});

  void _onOpen(PandaSend send) {
    _send = send;
    _giveUp?.cancel();
    _giveUp = Timer(const Duration(seconds: 25), () {
      if (mounted && !_ready) setState(() => _failed = true);
    });
  }

  void _onMessage(Map<String, dynamic> message) {
    switch (message['type']) {
      case 'ready':
        _giveUp?.cancel();
        _send?.call(widget.day.toMessage());
        _sendActive();
        _sendTime();
        _dress();
        _sendAct();
        setState(() => _ready = true);
        widget.onLive?.call(true);
      case 'slow':
        Companion.rememberSlow();
        setState(() => _failed = true);
        widget.onLive?.call(false);
      case 'failed':
        setState(() => _failed = true);
        widget.onLive?.call(false);
    }
  }

  void _tap(TapUpDetails details) {
    if (widget.onTap != null) return widget.onTap!();
    if (!_ready || _failed) return;
    _send?.call({
      'type': 'tap',
      'x': details.localPosition.dx / widget.width,
      'y': details.localPosition.dy / widget.height,
    });
  }

  @override
  Widget build(BuildContext context) {
    final mood = widget.day.mood;
    // The one that decides whether there is a panda to show: with something in
    // its hand it is another picture.
    final look =
        widget.time?.on(PandaLook.saved.value) ?? PandaLook.saved.value;
    final asleep = widget.time?.asleep ?? false;
    final pose = asleep ? 'sleeping' : mood.name;
    final picture = Companion.stillUrl(pose, look.items['hand']);
    final live = _started && !_failed && !_calm && pandaFrameSupported;
    final shown = !_missing.contains(picture) || (live && _ready);
    if (_shown != shown) {
      _shown = shown;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onShown?.call(shown);
      });
    }
    if (!shown) {
      // Keep the frame loading, without holding an empty space open.
      return live
          ? Stack(children: [
              widget.instead,
              SizedBox(width: 0, height: 0, child: _frame()),
            ])
          : widget.instead;
    }
    final panda = Semantics(
      image: true,
      button: widget.onTap != null,
      onTap: widget.onTap,
      label: switch (mood) {
        _ when asleep =>
          context.tr('Your panda, asleep', 'তোমার পান্ডা, ঘুমাচ্ছে'),
        PandaMood.sleepy =>
          context.tr('Your panda, a bit sleepy', 'তোমার পান্ডা, একটু ঘুম ঘুম'),
        PandaMood.happy =>
          context.tr('Your panda, happy', 'তোমার পান্ডা, খুশি'),
        PandaMood.glowing =>
          context.tr('Your panda, full of energy', 'তোমার পান্ডা, দারুণ চনমনে'),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        excludeFromSemantics: true,
        onTapUp: _tap,
        child: SizedBox(
          width: widget.width,
          height: widget.height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (!(live && _ready))
                PandaStill(
                  pose: pose,
                  look: look,
                  onMissing: () {
                    if (mounted && !_missing.contains(picture)) {
                      setState(() => _missing.add(picture));
                    }
                  },
                ),
              if (live) IgnorePointer(child: _frame()),
            ],
          ),
        ),
      ),
    );
    final onTap = widget.onTap;
    if (onTap == null) return panda;
    // Tab reaches it, and Enter or Space opens it.
    return MergeSemantics(
        child: FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(onInvoke: (_) {
          onTap();
          return null;
        }),
      },
      child: panda,
    ));
  }

  final GlobalKey _frameKey = GlobalKey();

  Widget _frame() =>
      PandaFrame(key: _frameKey, onOpen: _onOpen, onMessage: _onMessage);
}
