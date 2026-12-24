import 'package:flutter/widgets.dart';

import 'panda_frame_api.dart';

bool get pandaFrameSupported => false;

class PandaFrame extends StatelessWidget {
  final void Function(PandaSend send) onOpen;
  final void Function(Map<String, dynamic> message) onMessage;

  final bool inRoom;

  const PandaFrame({
    super.key,
    required this.onOpen,
    required this.onMessage,
    this.inRoom = false,
  });

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
