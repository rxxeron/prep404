import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import '../theme/prep404_palette.dart';

/// Press feedback driven by a spring simulation and disabled with Reduce Motion.
class ScalePressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final double pressedScale;
  final String? semanticLabel;

  const ScalePressable({
    super.key,
    required this.child,
    required this.onPressed,
    this.pressedScale = 0.97,
    this.semanticLabel,
  });

  @override
  State<ScalePressable> createState() => _ScalePressableState();
}

class _ScalePressableState extends State<ScalePressable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController.unbounded(
    vsync: this,
    value: 1,
  );

  void _animateTo(double target) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = target;
      return;
    }
    _controller.animateWith(
      SpringSimulation(
        const SpringDescription(
          mass: Prep404Motion.springMass,
          stiffness: Prep404Motion.springStiffness,
          damping: Prep404Motion.springDamping,
        ),
        _controller.value,
        target,
        0,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        enabled: widget.onPressed != null,
        label: widget.semanticLabel,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: widget.onPressed == null
              ? null
              : (_) => _animateTo(widget.pressedScale),
          onTapUp: widget.onPressed == null ? null : (_) => _animateTo(1),
          onTap: widget.onPressed,
          onTapCancel: () => _animateTo(1),
          child: AnimatedBuilder(
            animation: _controller,
            child: widget.child,
            builder: (context, child) => Transform.scale(
              scale: _controller.value,
              child: child,
            ),
          ),
        ),
      );
}

class EditorialCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  const EditorialCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Prep404Space.md),
    this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? palette.surface,
        borderRadius: BorderRadius.circular(Prep404Radius.lg),
        border: Border.all(color: palette.border),
        boxShadow: Prep404Shadows.soft,
      ),
      child: child,
    );
    if (onTap == null) return card;
    return ScalePressable(
      onPressed: onTap,
      child: card,
    );
  }
}

class HairlineRow extends StatelessWidget {
  final List<Widget> children;
  final double spacing;

  const HairlineRow({
    super.key,
    required this.children,
    this.spacing = Prep404Space.sm,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        for (var index = 0; index < children.length; index++) ...[
          if (index > 0) ...[
            SizedBox(width: spacing),
            Container(width: 1, height: 24, color: palette.border),
            SizedBox(width: spacing),
          ],
          children[index],
        ],
      ],
    );
  }
}

class Prep404SegmentedControl<T extends Object> extends StatelessWidget {
  final List<T> values;
  final T selected;
  final String Function(T value) labelBuilder;
  final ValueChanged<T> onChanged;

  const Prep404SegmentedControl({
    super.key,
    required this.values,
    required this.selected,
    required this.labelBuilder,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) => SegmentedButton<T>(
        segments: [
          for (final value in values)
            ButtonSegment<T>(value: value, label: Text(labelBuilder(value))),
        ],
        selected: {selected},
        showSelectedIcon: false,
        onSelectionChanged: (selection) {
          if (selection.isNotEmpty) onChanged(selection.first);
        },
      );
}

Future<T?> showPrep404BottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool useSafeArea = true,
}) =>
    showModalBottomSheet<T>(
      context: context,
      builder: builder,
      isScrollControlled: isScrollControlled,
      useSafeArea: useSafeArea,
      showDragHandle: true,
      backgroundColor: context.palette.surface,
      barrierColor: context.palette.overlay,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(Prep404Radius.xl),
        ),
      ),
    );

class ProgressRing extends StatelessWidget {
  final double progress;
  final double size;
  final double strokeWidth;
  final Widget? child;
  final Color? color;

  const ProgressRing({
    super.key,
    required this.progress,
    this.size = 48,
    this.strokeWidth = 4,
    this.child,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final clamped = progress.clamp(0.0, 1.0).toDouble();
    return Semantics(
      label: '${(clamped * 100).round()} percent complete',
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CircularProgressIndicator(
              value: clamped,
              strokeWidth: strokeWidth,
              backgroundColor: palette.borderSubtle,
              valueColor:
                  AlwaysStoppedAnimation<Color>(color ?? palette.primary),
              strokeCap: StrokeCap.round,
            ),
            if (child != null) child!,
          ],
        ),
      ),
    );
  }
}
