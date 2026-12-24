import 'dart:convert';
import 'dart:js_interop';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

import '../data/companion.dart';
import 'panda_frame_api.dart';

bool get pandaFrameSupported => true;

/// The live 3D panda page in a frame. Clicks and scrolling stay with the app.
class PandaFrame extends StatefulWidget {
  final void Function(PandaSend send) onOpen;
  final void Function(Map<String, dynamic> message) onMessage;

  /// The panda's own screen: with its room, and it feels touches itself.
  final bool inRoom;

  const PandaFrame({
    super.key,
    required this.onOpen,
    required this.onMessage,
    this.inRoom = false,
  });

  @override
  State<PandaFrame> createState() => _PandaFrameState();
}

class _PandaFrameState extends State<PandaFrame> {
  static final String _origin = Uri.parse(Companion.baseUrl).origin;
  web.HTMLIFrameElement? _frame;
  late final JSFunction _listener = _receive.toJS;

  @override
  void initState() {
    super.initState();
    web.window.addEventListener('message', _listener);
    widget.onOpen(_send);
  }

  @override
  void dispose() {
    web.window.removeEventListener('message', _listener);
    super.dispose();
  }

  void _receive(web.MessageEvent event) {
    if (event.origin != _origin) return;
    // Home stays under the panda's room: only this frame's own panda counts.
    final own = _frame?.contentWindow;
    if (own == null || !event.source.strictEquals(own).toDart) return;
    final data = event.data;
    if (data == null || !data.typeofEquals('string')) return;
    final message = readPandaMessage((data as JSString).toDart);
    if (message == null || !mounted) return;
    if (message['type'] == 'ready') _frame?.style.opacity = '1';
    widget.onMessage(message);
  }

  void _send(Map<String, Object?> message) => _frame?.contentWindow
      ?.postMessage(jsonEncode(message).toJS, _origin.toJS);

  @override
  Widget build(BuildContext context) => HtmlElementView.fromTagName(
        tagName: 'iframe',
        onElementCreated: (element) {
          _frame = (element as web.HTMLIFrameElement)
            ..src = Companion.pageUrl(inRoom: widget.inRoom)
            ..title = 'Panda'
            ..tabIndex = -1
            ..setAttribute('sandbox', 'allow-scripts allow-same-origin')
            ..setAttribute('aria-hidden', 'true');
          _frame!.style
            ..border = '0'
            ..width = '100%'
            ..height = '100%'
            ..background = 'transparent'
            // Browsers paint a frame grey until its first picture is there.
            ..opacity = '0'
            ..colorScheme = 'normal'
            ..pointerEvents = widget.inRoom ? 'auto' : 'none';
        },
      );
}
