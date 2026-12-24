import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../data/companion.dart';
import 'panda_frame_api.dart';

/// Phones only. Widget tests have no web view, so they use the still picture.
bool get pandaFrameSupported =>
    WebViewPlatform.instance != null &&
    (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS);

/// The live 3D panda page in a see-through web view.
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
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..addJavaScriptChannel('PandaApp', onMessageReceived: (m) {
        final message = readPandaMessage(m.message);
        if (message != null && mounted) widget.onMessage(message);
      })
      ..setNavigationDelegate(NavigationDelegate(
        // The panda page never leads anywhere else.
        onNavigationRequest: (request) =>
            request.url.startsWith('${Companion.baseUrl}/')
                ? NavigationDecision.navigate
                : NavigationDecision.prevent,
        onWebResourceError: (error) {
          if ((error.isForMainFrame ?? false) && mounted) {
            widget.onMessage(const {'panda': 1, 'type': 'failed'});
          }
        },
      ))
      ..loadRequest(Uri.parse(Companion.pageUrl(inRoom: widget.inRoom)));
    widget.onOpen(_send);
  }

  void _send(Map<String, Object?> message) {
    // Encoded twice: the page receives plain text, never code.
    final text = jsonEncode(jsonEncode(message));
    _controller
        .runJavaScript('window.pandaTake && window.pandaTake($text)')
        .catchError((_) {});
  }

  @override
  Widget build(BuildContext context) => WebViewWidget(
        controller: _controller,
        gestureRecognizers: {
          if (widget.inRoom)
            Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
        },
      );
}
