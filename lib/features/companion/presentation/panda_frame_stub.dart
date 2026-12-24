import 'package:flutter/widgets.dart';

import 'panda_frame_api.dart';

bool get pandaFrameSupported => false;

class PandaFrame extends StatelessWidget {
  final void Function(PandaSend send) onOpen;
  final void Function(Map<String, dynamic> message) onMessage;

  const PandaFrame({super.key, required this.onOpen, required this.onMessage});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
