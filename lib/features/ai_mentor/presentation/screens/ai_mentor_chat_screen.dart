import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../../core/repositories/ai_mentor_repository.dart';
import '../../../../core/repositories/app_bootstrap_repository.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/readable_width.dart';
import '../ai_words.dart';
import '../widgets/prep_markdown_math_view.dart';
import '../../../human_mentor/presentation/screens/ask_mentor_sheet.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/services/remote_config_service.dart';
import '../../../../core/widgets/feature_gate.dart';
import '../../../../core/widgets/page_width.dart';

/// Chat with Bhaiya, the AI study helper, in English, Bangla or Banglish. While
/// there is no answer it says why: waiting in line, waking up or thinking.
class AiMentorChatScreen extends StatefulWidget {
  final String? initialSessionId;
  final String contextType;
  final String? contextRefId;
  final Map<String, dynamic>? contextPayload;
  final String? initialPrompt;

  const AiMentorChatScreen({
    super.key,
    this.initialSessionId,
    this.contextType = 'general',
    this.contextRefId,
    this.contextPayload,
    this.initialPrompt,
  });

  @override
  State<AiMentorChatScreen> createState() => _AiMentorChatScreenState();
}

class _AiMentorChatScreenState extends State<AiMentorChatScreen> {
  final AiMentorRepository _repo = AiMentorRepository();
  final TextEditingController _inputController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  static const _maxMessageLength = 2000;

  String? _sessionId;
  String _sessionTitle = 'Prep404 Bhaiya';
  List<AiChatSessionItem> _sessions = [];
  List<AiChatMessageItem> _messages = [];
  bool _isLoadingHistory = true;
  bool _isStreaming = false;
  bool _fleetAvailable = false;

  /// A reply delivered just now proves Bhaiya is there, whatever the status
  /// check said. Old replies in a saved chat prove nothing.
  bool _replyDelivered = false;

  bool get _bhaiyaReady => _fleetAvailable || _replyDelivered;

  AiProgress _progress = const AiProgress('thinking');

  /// The question that got no answer, and why.
  ({String question, AiNoReply why})? _unanswered;

  List<Map<String, String>> get _starterPrompts {
    final dynamicPrompts = AppBootstrapRepository().aiStarterPrompts;
    if (dynamicPrompts.isNotEmpty) {
      return dynamicPrompts
          .map((p) => {
                'tag': p['label'] ?? 'Topic',
                'text': p['prompt'] ?? '',
              })
          .toList();
    }
    return const [];
  }

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  @override
  void dispose() {
    _inputController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _bootstrap() async {
    setState(() => _isLoadingHistory = true);
    final bootstrapFuture = AppBootstrapRepository().fetchBootstrap();
    final fleetFuture = _repo.fetchFleetAvailable();
    final sessionsFuture = _repo.fetchSessions();

    await bootstrapFuture;
    final fleet = await fleetFuture;
    final sessions = await sessionsFuture;
    if (!mounted) return;

    setState(() {
      _fleetAvailable = fleet;
      _sessions = sessions;
    });

    if (widget.initialSessionId != null) {
      await _openSession(widget.initialSessionId!);
    } else if (widget.initialPrompt != null && widget.initialPrompt!.isNotEmpty) {
      setState(() => _isLoadingHistory = false);
      if (RemoteConfigService().isFeatureEnabled('aiBhaiya')) {
        await _sendMessage(widget.initialPrompt!);
      } else {
        // Not sent behind the notice; it waits here until the tutor is back.
        _inputController.text = widget.initialPrompt!;
      }
    } else {
      setState(() => _isLoadingHistory = false);
    }
  }

  Future<void> _openSession(String sessionId) async {
    setState(() => _isLoadingHistory = true);
    final msgs = await _repo.fetchMessages(sessionId);
    final match = _sessions.where((s) => s.id == sessionId).firstOrNull;
    if (!mounted) return;
    setState(() {
      _sessionId = sessionId;
      _sessionTitle = match?.title ?? 'Prep404 Bhaiya';
      _messages = msgs;
      _unanswered = null;
      _isLoadingHistory = false;
    });
    _scrollToBottom();
  }

  void _startFreshChat() {
    setState(() {
      _sessionId = null;
      _sessionTitle = 'Prep404 Bhaiya';
      _messages = [];
      _unanswered = null;
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      final target = _scrollController.position.maxScrollExtent;
      if (target <= 0) return;
      _scrollController.animateTo(
        target,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    });
  }

  Future<void> _sendMessage(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || _isStreaming) return;
    _inputController.clear();

    // Asking the same thing again after a failure adds no second bubble.
    final again = _unanswered?.question == text;
    setState(() {
      _isStreaming = true;
      _progress = const AiProgress('thinking');
      _unanswered = null;
    });

    try {
      // Create a DB session on the first message
      if (_sessionId == null) {
        final created = await _repo.createSession(
          contextType: widget.contextType,
          contextRefId: widget.contextRefId,
          contextPayload: widget.contextPayload,
        );
        _sessionId = created.id;
        _sessions = [created, ..._sessions];
      }

      final tempUserId = 'local_u_${DateTime.now().millisecondsSinceEpoch}';
      final tempAsstId = 'local_a_${DateTime.now().millisecondsSinceEpoch}';

      setState(() {
        _messages = [
          ..._messages,
          if (!again)
            AiChatMessageItem(id: tempUserId, role: 'user', content: text),
          AiChatMessageItem(
            id: tempAsstId,
            role: 'assistant',
            content: '',
            isStreaming: true,
          ),
        ];
      });
      _scrollToBottom();

      // The whole answer shows at once: half a formula would jump about.
      final buffer = StringBuffer();
      String? realAsstId;
      int? latencyMs;

      await for (final event in _repo.streamMessage(
        sessionId: _sessionId!,
        content: text,
      )) {
        if (!mounted) return;
        final type = event['type']?.toString();
        if (type == 'status') {
          setState(() => _progress = AiProgress.fromJson(event));
        } else if (type == 'meta') {
          final newTitle = event['sessionTitle']?.toString();
          if (newTitle != null && newTitle.isNotEmpty && newTitle != _sessionTitle) {
            setState(() => _sessionTitle = newTitle);
          }
        } else if (type == 'token') {
          final tok = event['token']?.toString() ?? '';
          if (tok.isNotEmpty) {
            buffer.write(tok);
          }
        } else if (type == 'done') {
          realAsstId = event['assistantMessageId']?.toString();
          latencyMs = (event['latencyMs'] as num?)?.toInt();
        }
      }

      if (!mounted) return;
      final finalContent = buffer.toString().trim();
      if (finalContent.isEmpty) throw const AiNoReply('ai_unavailable');
      setState(() {
        final idx = _messages.indexWhere((m) => m.id == tempAsstId);
        if (idx != -1) {
          _messages[idx] = _messages[idx].copyWith(
            id: realAsstId ?? tempAsstId,
            content: finalContent,
            latencyMs: latencyMs,
            isStreaming: false,
          );
        }
        _isStreaming = false;
        _replyDelivered = true;
      });
      _scrollToBottom();
      _repo.fetchSessions().then((list) {
        if (mounted) setState(() => _sessions = list);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.removeWhere((m) => m.isStreaming && m.content.isEmpty);
        _isStreaming = false;
        _replyDelivered = false;
        _unanswered = (
          question: text,
          why: e is AiNoReply ? e : const AiNoReply('ai_unavailable'),
        );
      });
      _scrollToBottom();
    }
  }

  void _openHistorySheet() {
    final colors = context.colors;
    showModalBottomSheet(
      context: context,
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colors.border,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Text(
                      'Past Conversations',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: colors.textPrimary,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.pop(ctx);
                        _startFreshChat();
                      },
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: const Text('New Chat'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (_sessions.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Text(
                      'No saved conversations yet. Say hi to Bhaiya!',
                      style: TextStyle(color: colors.textSecondary, fontSize: 13.5),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: _sessions.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 6),
                      itemBuilder: (_, idx) {
                        final s = _sessions[idx];
                        final isCurrent = s.id == _sessionId;
                        return ListTile(
                          dense: true,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: BorderSide(
                              color: isCurrent ? colors.primary : colors.border,
                            ),
                          ),
                          leading: Icon(
                            Icons.chat_bubble_outline_rounded,
                            color: isCurrent ? colors.primary : colors.textSecondary,
                            size: 20,
                          ),
                          title: Text(
                            s.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: colors.textPrimary,
                              fontSize: 13.5,
                            ),
                          ),
                          subtitle: Text(
                            '${s.messageCount} messages',
                            style: TextStyle(
                                fontSize: 12, color: colors.textSecondary),
                          ),
                          trailing: IconButton(
                            icon: Icon(Icons.delete_outline_rounded,
                                size: 18, color: colors.textSecondary),
                            onPressed: () async {
                              final deleted = await _repo.archiveSession(s.id);
                              if (!mounted) return;
                              if (!deleted) {
                                if (ctx.mounted) Navigator.pop(ctx);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'This chat could not be deleted. Please try again.'),
                                  ),
                                );
                                return;
                              }
                              setState(() {
                                _sessions.removeWhere((x) => x.id == s.id);
                                if (_sessionId == s.id) _startFreshChat();
                              });
                              if (ctx.mounted) Navigator.pop(ctx);
                            },
                          ),
                          onTap: () {
                            Navigator.pop(ctx);
                            _openSession(s.id);
                          },
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Hand off to a human mentor, carrying the question and how far the AI hints went.
  void _askHumanMentor() {
    final isQuestion = widget.contextType.contains('question');
    final hints = _messages
        .where((m) => m.role == 'assistant' && m.content.trim().isNotEmpty)
        .length;
    showAskMentorSheet(
      context,
      questionId: isQuestion ? widget.contextRefId : null,
      hintsSeen: hints > 3 ? 3 : hints,
    );
  }

  @override
  Widget build(BuildContext context) =>
      FeatureGate(feature: 'aiBhaiya', builder: _page);

  Widget _page(BuildContext context) {
    final colors = context.colors;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: colors.surface,
        elevation: 0.5,
        title: Row(
          children: [
            CircleAvatar(
              radius: 17,
              backgroundColor: colors.primary.withValues(alpha: 0.14),
              child: Icon(Icons.psychology_alt_rounded,
                  size: 20, color: colors.primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _sessionTitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: colors.textPrimary,
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: _bhaiyaReady
                              ? colors.accentEmerald
                              : colors.accentAmber,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          _bhaiyaReady
                              ? 'AI study helper • English / বাংলা / Banglish'
                              : context.tr('AI study helper • resting now',
                                  'AI স্টাডি হেল্পার • এখন বিশ্রামে'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: AppStrings.of(context).mentorAskHuman,
            onPressed: _askHumanMentor,
            icon: Icon(Icons.support_agent_rounded, color: colors.deepPlum),
          ),
          IconButton(
            tooltip: 'Chat History',
            onPressed: _openHistorySheet,
            icon: Icon(Icons.history_rounded, color: colors.textPrimary),
          ),
          IconButton(
            tooltip: 'New Chat',
            onPressed: _isStreaming ? null : _startFreshChat,
            icon: Icon(Icons.add_comment_outlined, color: colors.primary),
          ),
        ],
      ),
      body: PageWidth(maxWidth: PageWidth.cards, child: Column(
        children: [
          Expanded(
            child: _isLoadingHistory
                ? Center(
                    child: CircularProgressIndicator(color: colors.primary),
                  )
                : _messages.isEmpty
                    ? _buildEmptyWelcome(colors)
                    : LayoutBuilder(
                        builder: (context, box) => ListView.builder(
                          controller: _scrollController,
                          padding: EdgeInsets.symmetric(
                              horizontal: readableGutter(box.maxWidth),
                              vertical: 16),
                          itemCount:
                              _messages.length + (_unanswered == null ? 0 : 1),
                          itemBuilder: (context, idx) =>
                              idx == _messages.length
                                  ? _buildNoReply(colors)
                                  : _buildMessageBubble(_messages[idx], colors),
                        ),
                      ),
          ),
          _buildInputBar(colors),
        ],
      )),
    );
  }

  Widget _buildEmptyWelcome(AppColors colors) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const SizedBox(height: 18),
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.support_agent_rounded,
                size: 36, color: colors.primary),
          ),
          const SizedBox(height: 14),
          Text(
            'Assalamu Alaikum! Ask Bhaiya Anything',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context.tr(
                'Write in English, বাংলা or Banglish about any subject, your study plan or exam stress. Bhaiya is an AI and can be wrong, so check important answers.',
                'যেকোনো বিষয়, পড়ার প্ল্যান বা পরীক্ষার চাপ নিয়ে বাংলা, English বা Banglish-এ লেখো। ভাইয়া একটা AI, ভুল হতে পারে, তাই জরুরি উত্তর মিলিয়ে নিও।'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              color: colors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 22),
          ..._starterPrompts.map((item) {
            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: () => _sendMessage(item['text']!),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: colors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          item['tag']!,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: colors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          item['text']!,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: colors.textPrimary,
                          ),
                        ),
                      ),
                      Icon(Icons.arrow_forward_ios_rounded,
                          size: 13, color: colors.textSecondary),
                    ],
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(AiChatMessageItem msg, AppColors colors) {
    final isUser = msg.role == 'user';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: math.min(MediaQuery.sizeOf(context).width * 0.84, 620),
        ),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: isUser ? colors.primary : colors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 16),
          ),
          border: isUser ? null : Border.all(color: colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser && msg.isStreaming)
              _BhaiyaTypingIndicator(
                text: _progress.words(context),
                dotColor: colors.primary,
                textColor: colors.textSecondary,
              )
            else
              PrepMarkdownMathView(
                data: msg.content,
                isUserBubble: isUser,
                baseStyle: TextStyle(
                  fontSize: 14.5,
                  height: 1.45,
                  color: isUser ? Colors.white : colors.textPrimary,
                ),
              ),
            if (!isUser && !msg.isStreaming && !msg.id.startsWith('local_')) ...[
              const SizedBox(height: 6),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  InkWell(
                    onTap: () => _setFeedback(msg, 'up'),
                    child: Icon(
                      msg.feedback == 'up'
                          ? Icons.thumb_up_rounded
                          : Icons.thumb_up_outlined,
                      size: 14,
                      color: msg.feedback == 'up'
                          ? colors.accentEmerald
                          : colors.textMuted,
                    ),
                  ),
                  const SizedBox(width: 12),
                  InkWell(
                    onTap: () => _setFeedback(msg, 'down'),
                    child: Icon(
                      msg.feedback == 'down'
                          ? Icons.thumb_down_rounded
                          : Icons.thumb_down_outlined,
                      size: 14,
                      color: msg.feedback == 'down'
                          ? colors.dangerRed
                          : colors.textMuted,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// In the chat, where the answer would have been, with a way to go on.
  Widget _buildNoReply(AppColors colors) {
    final unanswered = _unanswered!;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 620),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        decoration: BoxDecoration(
          color: colors.surfaceElevated,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              liveRegion: true,
              child: Text(
                unanswered.why.words(context),
                style: TextStyle(
                    fontSize: 14.5, height: 1.45, color: colors.textPrimary),
              ),
            ),
            Wrap(
              children: [
                if (unanswered.why.canRetry)
                  TextButton(
                    onPressed: () => _sendMessage(unanswered.question),
                    child: Text(context.tr('Try again', 'আবার চেষ্টা করো')),
                  ),
                TextButton(
                  onPressed: _askHumanMentor,
                  child: Text(AppStrings.of(context).mentorAskHuman),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _setFeedback(AiChatMessageItem msg, String fb) async {
    setState(() {
      final idx = _messages.indexWhere((m) => m.id == msg.id);
      if (idx != -1) {
        _messages[idx] = _messages[idx].copyWith(feedback: fb);
      }
    });
    await _repo.sendFeedback(msg.id, fb);
  }

  Widget _buildInputBar(AppColors colors) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border(top: BorderSide(color: colors.border)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _inputController,
                minLines: 1,
                maxLines: 4,
                maxLength: _maxMessageLength,
                buildCounter: (_,
                        {required currentLength,
                        required isFocused,
                        maxLength}) =>
                    currentLength < _maxMessageLength * 0.8
                        ? null
                        : Text('$currentLength/$maxLength'),
                textInputAction: TextInputAction.send,
                onSubmitted: _sendMessage,
                decoration: InputDecoration(
                  hintText: 'Ask Bhaiya in English, বাংলা or Banglish...',
                  hintStyle: TextStyle(fontSize: 13.5, color: colors.textMuted),
                  filled: true,
                  fillColor: colors.background,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide(color: colors.border),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(22),
                    borderSide: BorderSide(color: colors.border),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _isStreaming
                  ? null
                  : () => _sendMessage(_inputController.text),
              style: IconButton.styleFrom(
                backgroundColor: colors.primary,
                foregroundColor: Colors.white,
              ),
              icon: _isStreaming
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 20),
            ),
          ],
        ),
      ),
    );
  }
}

/// What Bhaiya is doing, with three moving dots.
class _BhaiyaTypingIndicator extends StatefulWidget {
  final String text;
  final Color dotColor;
  final Color textColor;

  const _BhaiyaTypingIndicator({
    required this.text,
    required this.dotColor,
    required this.textColor,
  });

  @override
  State<_BhaiyaTypingIndicator> createState() => _BhaiyaTypingIndicatorState();
}

class _BhaiyaTypingIndicatorState extends State<_BhaiyaTypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Semantics(
            liveRegion: true,
            child: Text(
              widget.text,
              style: TextStyle(
                  fontSize: 14.5, height: 1.4, color: widget.textColor),
            ),
          ),
        ),
        const SizedBox(width: 6),
        AnimatedBuilder(
          animation: _controller,
          builder: (_, __) {
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(3, (index) {
                final phase = (_controller.value - index * 0.2) % 1.0;
                final wave = phase < 0.5 ? (phase * 2) : ((1.0 - phase) * 2);
                final opacity = 0.3 + (0.7 * wave);
                final offsetY = -2.5 * wave;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 1.5),
                  child: Transform.translate(
                    offset: Offset(0, offsetY),
                    child: Opacity(
                      opacity: opacity,
                      child: Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: widget.dotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            );
          },
        ),
      ],
    );
  }
}
