import 'package:flutter/widgets.dart';

import '../data/companion.dart';
import '../data/panda_look.dart';

/// The panda's picture with its outfit, where the live one cannot be drawn.
/// Each thing it has on is a layer of its own in the same pose, so every mix
/// works. What has no picture yet is simply left out.
class PandaStill extends StatelessWidget {
  /// From back to front. Something in the hand is not here: it takes the
  /// pencil away, so that picture replaces the whole panda.
  static const _places = ['back', 'chest', 'scarf', 'ears', 'face', 'head'];

  /// A mood, or `sleeping`.
  final String pose;
  final PandaLook look;

  /// The panda itself could not be loaded.
  final VoidCallback? onMissing;
  final String? label;

  const PandaStill({
    super.key,
    required this.pose,
    required this.look,
    this.onMissing,
    this.label,
  });

  @override
  Widget build(BuildContext context) {
    final hand = look.items['hand'];
    final plain = _image(Companion.stillUrl(pose), onMissing: onMissing);
    return Semantics(
      image: label != null,
      label: label,
      child: Stack(fit: StackFit.expand, children: [
        if (hand == null)
          plain
        else
          _image(Companion.stillUrl(pose, hand), instead: plain),
        for (final place in _places)
          if (look.items[place] case final id?)
            _image(Companion.stillUrl(pose, id)),
      ]),
    );
  }

  static Widget _image(String url,
          {Widget instead = const SizedBox.shrink(),
          VoidCallback? onMissing}) =>
      Image.network(
        url,
        key: ValueKey(url),
        fit: BoxFit.contain,
        gaplessPlayback: true,
        excludeFromSemantics: true,
        errorBuilder: (_, __, ___) {
          if (onMissing != null) {
            WidgetsBinding.instance.addPostFrameCallback((_) => onMissing());
          }
          return instead;
        },
      );
}
