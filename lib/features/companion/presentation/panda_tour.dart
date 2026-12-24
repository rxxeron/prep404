import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/theme/redesign_tokens.dart';
import '../data/companion.dart';
import '../data/panda_tour_plan.dart';
import 'live_panda.dart';

/// Marks something on a screen that the tour can point at by [name].
class PandaTourTarget extends StatefulWidget {
  final String name;
  final Widget child;

  const PandaTourTarget({super.key, required this.name, required this.child});

  static final Map<String, BuildContext> _onScreen = {};

  static BuildContext? find(String name) {
    final context = _onScreen[name];
    return context != null && context.mounted ? context : null;
  }

  @override
  State<PandaTourTarget> createState() => _PandaTourTargetState();
}

class _PandaTourTargetState extends State<PandaTourTarget> {
  @override
  void initState() {
    super.initState();
    PandaTourTarget._onScreen[widget.name] = context;
  }

  @override
  void dispose() {
    if (identical(PandaTourTarget._onScreen[widget.name], context)) {
      PandaTourTarget._onScreen.remove(widget.name);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The panda shows a new learner around: one thing is lit, the rest is dimmed.
class PandaTour extends StatefulWidget {
  final List<PandaTourStep> steps;

  const PandaTour({super.key, required this.steps});

  /// Set from Settings: Home opens the tour when it is next in front.
  static final ValueNotifier<bool> asked = ValueNotifier<bool>(false);

  /// Opens over the screen in front. Steps whose target is not there are left
  /// out, and with none left nothing opens.
  static Future<void> open(BuildContext context, PandaTourPlan plan) async {
    final steps = [
      for (final s in plan.steps)
        if (PandaTourTarget.find(s.target) != null) s
    ];
    if (steps.isEmpty) return;
    await Navigator.of(context, rootNavigator: true).push(
      PageRouteBuilder<void>(
        opaque: false,
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 160),
        pageBuilder: (_, __, ___) => PandaTour(steps: steps),
        transitionsBuilder: (_, animation, __, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  State<PandaTour> createState() => _PandaTourState();
}

class _PandaTourState extends State<PandaTour> {
  int _step = 0;
  Rect? _lit;
  Timer? _follow;
  bool _closed = false;
  ScrollableState? _page;
  PandaAct _act = PandaAct.react('tour_start');

  @override
  void initState() {
    super.initState();
    Companion.changes.addListener(_pandaChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _show(0));
    // Home may still be moving into place, or change size when data arrives.
    _follow = Timer.periodic(const Duration(milliseconds: 200), (_) {
      if (_lit != null) _measure();
    });
  }

  @override
  void dispose() {
    Companion.changes.removeListener(_pandaChanged);
    _follow?.cancel();
    super.dispose();
  }

  void _pandaChanged() {
    if (!Companion.isOn) _close();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The window or the text size changed: find the target again.
    MediaQuery.sizeOf(context);
    MediaQuery.textScalerOf(context);
    if (_lit != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    }
  }

  /// Closes once: a second tap must not close Home behind it.
  void _close() {
    if (!mounted || _closed) return;
    _closed = true;
    Navigator.of(context).pop();
  }

  Future<void> _show(int step) async {
    if (step >= widget.steps.length) return _close();
    var target = PandaTourTarget.find(widget.steps[step].target);
    final page = _page;
    if (target == null && page != null && page.mounted) {
      // A long page drops what is scrolled away, so look again from its top.
      page.position.jumpTo(page.position.minScrollExtent);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
      target = PandaTourTarget.find(widget.steps[step].target);
    }
    if (target == null || !target.mounted) return _show(step + 1);
    _page = Scrollable.maybeOf(target) ?? _page;
    if (!_inView(target)) {
      await Scrollable.ensureVisible(target,
          alignment: 0.3, duration: const Duration(milliseconds: 200));
      if (!mounted) return;
    }
    _step = step;
    _measure(look: step > 0);
  }

  /// Whether [target] is fully on screen, with room for the words.
  bool _inView(BuildContext target) {
    final box = target.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return false;
    final rect = box.localToGlobal(Offset.zero) & box.size;
    final height = MediaQuery.sizeOf(context).height;
    return rect.top >= 0 &&
        rect.bottom <= height &&
        math.max(rect.top, height - rect.bottom) >= 240;
  }

  void _measure({bool look = false}) {
    if (!mounted) return;
    final box =
        PandaTourTarget.find(widget.steps[_step].target)?.findRenderObject();
    final here = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize || here is! RenderBox) {
      return;
    }
    final lit = box.localToGlobal(Offset.zero, ancestor: null) & box.size;
    final size = here.size;
    final next = lit.shift(-here.localToGlobal(Offset.zero)).inflate(6);
    if (!look && next == _lit) return;
    setState(() {
      _lit = next;
      if (look) {
        final below = _isBelow(size);
        _act = PandaAct.look(
            (lit.center.dx / size.width * 2 - 1.4).clamp(-1.0, 1.0).toDouble(),
            below ? .8 : -.8);
      }
    });
  }

  /// The words go where there is more room: under the lit thing, or above it.
  bool _isBelow(Size size) => _lit!.center.dy < size.height / 2;

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final lit = _lit;
    final last = _step + 1 >= widget.steps.length;
    final step = widget.steps[_step];
    return Material(
      type: MaterialType.transparency,
      child: LayoutBuilder(builder: (context, box) {
        final size = box.biggest;
        final safe = MediaQuery.paddingOf(context);
        final below = lit == null || _isBelow(size);
        final width = math.min(size.width - 24, 420.0);
        final left = lit == null
            ? 12.0
            : (lit.center.dx - width / 2)
                .clamp(12.0, math.max(12.0, size.width - width - 12))
                .toDouble();
        return Stack(
          children: [
            Positioned.fill(
              child: ExcludeSemantics(
                child: CustomPaint(painter: _Dim(lit, c.accentSunshine)),
              ),
            ),
            if (lit != null)
              Positioned(
                left: left,
                width: width,
                top: below ? lit.bottom + 14 : null,
                bottom: below
                    ? null
                    : math.max(size.height - lit.top + 14, safe.bottom + 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(RedesignSpacing.s16),
                        decoration: BoxDecoration(
                          color: c.surfaceCard,
                          borderRadius: BorderRadius.circular(RedesignRadii.lg),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(
                              liveRegion: true,
                              child: Text(
                                context.tr(step.en, step.bn),
                                style: RedesignTypography.labelButton(
                                    c.textPrimary),
                              ),
                            ),
                            const SizedBox(height: RedesignSpacing.s8),
                            Wrap(
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: RedesignSpacing.s8,
                              children: [
                                Text(
                                  context.tr(
                                      '${_step + 1} of ${widget.steps.length}',
                                      '${widget.steps.length} টির ${_step + 1}'),
                                  style: RedesignTypography.bodyCaption(
                                      c.textMuted),
                                ),
                                if (!last)
                                  TextButton(
                                    onPressed: _close,
                                    style: TextButton.styleFrom(
                                      minimumSize: const Size(48, 48),
                                      textStyle: RedesignTypography.labelButton(
                                          c.textBrand),
                                      foregroundColor: c.textBrand,
                                    ),
                                    child: Text(context.tr('Skip', 'বাদ দাও')),
                                  ),
                                FilledButton(
                                  onPressed: () => _show(_step + 1),
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                    textStyle: RedesignTypography.labelButton(
                                        c.textOnPrimary),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(
                                          RedesignRadii.md),
                                    ),
                                    backgroundColor: c.actionPrimary,
                                    foregroundColor: c.textOnPrimary,
                                  ),
                                  child: Text(last
                                      ? context.tr('Got it', 'বুঝেছি')
                                      : context.tr('Next', 'পরেরটা')),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    LivePanda(
                      width: width < 340 ? 112 : 140,
                      day: const PandaDay.celebrating(),
                      act: _act,
                    ),
                  ],
                ),
              ),
          ],
        );
      }),
    );
  }
}

/// Dims everything but the lit rectangle.
class _Dim extends CustomPainter {
  final Rect? lit;
  final Color edge;

  const _Dim(this.lit, this.edge);

  @override
  void paint(Canvas canvas, Size size) {
    // Even-odd leaves the second shape open. Path.combine does not cut the hole
    // on the web.
    final all = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    final dim = Paint()..color = const Color(0xC7000000);
    final hole = lit;
    if (hole == null) {
      canvas.drawPath(all, dim);
      return;
    }
    final shape = RRect.fromRectAndRadius(hole, const Radius.circular(18));
    canvas.drawPath(all..addRRect(shape), dim);
    canvas.drawRRect(
        shape,
        Paint()
          ..color = edge
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3);
  }

  @override
  bool shouldRepaint(_Dim old) => old.lit != lit || old.edge != edge;
}
