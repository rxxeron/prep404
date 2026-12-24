import 'dart:async';

import 'package:flutter/material.dart';

import '../data/companion.dart';
import '../data/panda_time.dart';
import 'live_panda.dart';

/// The panda in front of a round window of sky: sipping tea in the morning,
/// under kites in the afternoon and asleep under the moon at night.
class PandaAtHome extends StatefulWidget {
  /// Of the sky; the panda is a little smaller.
  final double width;
  final PandaDay day;
  final bool active;
  final VoidCallback? onTap;
  final PandaAct? act;

  const PandaAtHome({
    super.key,
    required this.width,
    required this.day,
    this.active = true,
    this.onTap,
    this.act,
  });

  @override
  State<PandaAtHome> createState() => _PandaAtHomeState();
}

class _PandaAtHomeState extends State<PandaAtHome> {
  /// A timer stands still while the device sleeps, so the clock is also read
  /// on coming back and every few minutes.
  static const _recheck = Duration(minutes: 5);

  Timer? _next;
  late final AppLifecycleListener _back;
  PandaTime _time = PandaTime.now;

  /// Without a panda there is no sky either, and the words get the space.
  bool _shown = true;

  @override
  void initState() {
    super.initState();
    _back = AppLifecycleListener(onResume: _readClock);
    _readClock();
  }

  void _readClock() {
    _next?.cancel();
    final time = PandaTime.now;
    if (time != _time) setState(() => _time = time);
    final wait = PandaTime.untilNext + const Duration(seconds: 1);
    _next = Timer(wait < _recheck ? wait : _recheck, _readClock);
  }

  @override
  void dispose() {
    _next?.cancel();
    _back.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final time = _time;
    return SizedBox(
      width: _shown ? widget.width : 0,
      child: Stack(alignment: Alignment.bottomCenter, children: [
        Positioned(
          top: 0,
          width: widget.width,
          height: widget.width,
          child: GestureDetector(
            onTap: widget.onTap,
            excludeFromSemantics: true,
            child: !_shown
                ? null
                : Image.network(
                    Companion.skyUrl(time.name),
                    gaplessPlayback: true,
                    excludeFromSemantics: true,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(top: _shown ? widget.width * .13 : 0),
          child: LivePanda(
            width: widget.width * .84,
            day: widget.day,
            time: time,
            active: widget.active,
            act: widget.act,
            onTap: widget.onTap,
            onShown: (shown) => setState(() => _shown = shown),
            // Home comes first: it is there to start studying.
            startAfter: const Duration(seconds: 2),
          ),
        ),
      ]),
    );
  }
}
