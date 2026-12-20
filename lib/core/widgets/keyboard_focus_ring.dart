import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Outlines the focused control while someone is moving with the keyboard.
///
/// Material draws its own focus tint under the control, so any button with a
/// solid background hides it. This ring is drawn above the whole app instead.
class KeyboardFocusRing extends StatefulWidget {
  final Widget child;

  const KeyboardFocusRing({super.key, required this.child});

  @override
  State<KeyboardFocusRing> createState() => _KeyboardFocusRingState();
}

class _KeyboardFocusRingState extends State<KeyboardFocusRing> {
  final _rect = ValueNotifier<Rect?>(null);
  bool _usingKeyboard = false;
  bool _tracking = false;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_onKey);
    FocusManager.instance.addListener(_follow);
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_onKey);
    FocusManager.instance.removeListener(_follow);
    _rect.dispose();
    super.dispose();
  }

  bool _onKey(KeyEvent event) {
    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.tab) {
      _usingKeyboard = true;
      _follow();
      WidgetsBinding.instance.ensureVisualUpdate();
    }
    return false;
  }

  void _onPointerDown(PointerDownEvent _) {
    _usingKeyboard = false;
    _rect.value = null;
  }

  /// Re-measures after every frame while in use, so the ring follows scrolling.
  void _follow() {
    if (!_usingKeyboard || _tracking) return;
    _tracking = true;
    // Waits for the next frame without asking for one, so an idle page stays idle.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _tracking = false;
      if (!mounted) return;
      _rect.value = _usingKeyboard ? _measure() : null;
      _follow();
    });
  }

  Rect? _measure() {
    final node = FocusManager.instance.primaryFocus;
    final target = node?.context;
    final self = context.findRenderObject();
    if (node == null || node is FocusScopeNode) return null;
    if (target == null || !target.mounted) return null;
    if (self is! RenderBox || !self.hasSize) return null;
    final box = target.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return null;
    // Text fields already show a focused border and a cursor.
    if (target.findAncestorWidgetOfExactType<EditableText>() != null) {
      return null;
    }
    final rect = box.localToGlobal(Offset.zero, ancestor: self) & box.size;
    // Page-wide focus nodes only listen for keys; they are not controls.
    if (rect.width > self.size.width * 0.9 &&
        rect.height > self.size.height * 0.6) {
      return null;
    }
    return rect;
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointerDown,
      child: CustomPaint(
        foregroundPainter: FocusRingPainter(_rect),
        child: widget.child,
      ),
    );
  }
}

@visibleForTesting
class FocusRingPainter extends CustomPainter {
  final ValueNotifier<Rect?> rect;

  FocusRingPainter(this.rect) : super(repaint: rect);

  @override
  void paint(Canvas canvas, Size size) {
    final target = rect.value;
    if (target == null) return;
    // Kept on screen for controls that touch the window edge.
    final ring = target.inflate(3).intersect((Offset.zero & size).deflate(3));
    if (ring.isEmpty) return;
    final shape = RRect.fromRectAndRadius(ring, const Radius.circular(12));
    final paint = Paint()..style = PaintingStyle.stroke;
    // White around plum, so one of the two shows on any background.
    canvas.drawRRect(
        shape,
        paint
          ..color = Colors.white
          ..strokeWidth = 5);
    canvas.drawRRect(
        shape,
        paint
          ..color = const Color(0xFF542747)
          ..strokeWidth = 2);
  }

  @override
  bool shouldRepaint(FocusRingPainter old) => old.rect != rect;
}
