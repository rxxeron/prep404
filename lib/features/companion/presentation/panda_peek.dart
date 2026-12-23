import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../data/companion.dart';

/// The panda looking over the edge of the answer sheet: smiling after a right
/// answer, only its eyes after a wrong one. It never takes touches, and shows
/// nothing at all if its clip has not arrived.
class PandaPeek extends StatefulWidget {
  final bool right;

  const PandaPeek({super.key, required this.right});

  /// Clip sizes, and how much of each stays above the edge.
  static const double rightWidth = 216;
  static const double wrongWidth = 200;
  static double _height(bool right) =>
      right ? rightWidth * 316 / 432 : wrongWidth * 239 / 432;
  static double above(bool right) => _height(right) * (right ? .8393 : .787);

  @override
  State<PandaPeek> createState() => _PandaPeekState();
}

class _PandaPeekState extends State<PandaPeek> {
  MemoryImage? _image;
  bool? _still;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_still == still) return;
    _still = still;
    Companion.clip(right: widget.right, still: still).then((Uint8List? bytes) {
      if (bytes == null || !mounted || _still != still) return;
      _image?.evict();
      setState(() => _image = MemoryImage(bytes));
    });
  }

  @override
  void dispose() {
    // Forget the played clip, so the next one starts from its first frame.
    _image?.evict();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final image = _image;
    if (image == null) return const SizedBox.shrink();
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Image(
          image: image,
          width: widget.right ? PandaPeek.rightWidth : PandaPeek.wrongWidth,
          height: PandaPeek._height(widget.right),
          fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
      ),
    );
  }
}
