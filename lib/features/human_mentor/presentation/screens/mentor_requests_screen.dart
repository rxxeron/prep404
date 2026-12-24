import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/repositories/human_mentor_repository.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/person_avatar.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import 'ask_mentor_sheet.dart';
import 'mentor_thread_screen.dart';
import '../../../../core/widgets/page_width.dart';

/// Shared status chip for mentor requests.
class MentorStatusChip extends StatelessWidget {
  final MentorRequestStatus status;
  const MentorStatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final s = AppStrings.of(context);
    final (label, color) = switch (status) {
      MentorRequestStatus.open => (s.mentorWaiting, colors.accentAmber),
      MentorRequestStatus.claimed => (s.mentorInProgress, colors.primary),
      MentorRequestStatus.answered => (s.mentorAnswered, colors.accentEmerald),
      MentorRequestStatus.closed => (s.mentorClosed, colors.textMuted),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(label,
          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: colors.textPrimary)),
    );
  }
}

class MentorRequestsScreen extends StatefulWidget {
  const MentorRequestsScreen({super.key});

  @override
  State<MentorRequestsScreen> createState() => _MentorRequestsScreenState();
}

class _MentorRequestsScreenState extends State<MentorRequestsScreen> {
  List<MentorRequest>? _items;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await HumanMentorRepository().fetchMyRequests();
      if (!mounted) return;
      setState(() {
        _items = items;
        _error = null;
      });
    } on MentorApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _ask() async {
    final id = await showAskMentorSheet(context);
    if (id == null || !mounted) return;
    await _load();
    if (!mounted || id.isEmpty) return;
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => MentorThreadScreen(requestId: id)));
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final s = AppStrings.of(context);
    final items = _items;
    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(title: Text(s.mentorMyQuestions)),
      floatingActionButton: (items?.isNotEmpty ?? false)
          ? FloatingActionButton.extended(
              onPressed: _ask,
              backgroundColor: colors.primary,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.support_agent_rounded),
              label: Text(s.mentorAsk),
            )
          : null,
      body: PageWidth(child: Column(
        children: [
          if (_error != null && items != null)
            Container(
              width: double.infinity,
              color: colors.dangerRed.withValues(alpha: 0.12),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Text(
                _error!,
                style: TextStyle(color: colors.dangerRed, fontSize: 13.5),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _load,
              color: colors.primary,
        child: _error != null && items == null
            ? ListView(children: [
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(_error!, textAlign: TextAlign.center, style: TextStyle(color: colors.textSecondary)),
                ),
              ])
            : items == null
                ? const PrepPageSkeleton()
                : items.isEmpty
                    ? ListView(padding: const EdgeInsets.all(32), children: [
                        const SizedBox(height: 48),
                        Icon(Icons.support_agent_rounded, size: 64, color: colors.deepPlum),
                        const SizedBox(height: 16),
                        Text(s.mentorEmptyTitle,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: colors.textPrimary)),
                        const SizedBox(height: 8),
                        Text(s.mentorEmptyBody,
                            textAlign: TextAlign.center, style: TextStyle(color: colors.textSecondary)),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: _ask,
                          style: FilledButton.styleFrom(
                              backgroundColor: colors.primary, minimumSize: const Size.fromHeight(52)),
                          icon: const Icon(Icons.support_agent_rounded),
                          label: Text(s.mentorAsk),
                        ),
                      ])
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
                        itemCount: items.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final r = items[i];
                          return Material(
                            color: colors.surface,
                            borderRadius: BorderRadius.circular(16),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () async {
                                await Navigator.of(context).push(MaterialPageRoute<void>(
                                    builder: (_) => MentorThreadScreen(requestId: r.id)));
                                _load();
                              },
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(minHeight: 48),
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                    Row(children: [
                                      MentorStatusChip(r.status),
                                      const Spacer(),
                                      if (r.rating != null)
                                        Text('★' * r.rating!, style: TextStyle(color: colors.accentSunshine)),
                                    ]),
                                    const SizedBox(height: 8),
                                    Text(r.subject,
                                        style: TextStyle(
                                            fontWeight: FontWeight.w700, fontSize: 15, color: colors.textPrimary)),
                                    if (r.lastMessage != null) ...[
                                      const SizedBox(height: 4),
                                      Text(r.lastMessage!,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(color: colors.textSecondary, fontSize: 13.5)),
                                    ],
                                    if (r.mentorName != null) ...[
                                      const SizedBox(height: 4),
                                      Row(children: [
                                        PersonAvatar(
                                            url: r.mentor?.photoUrl,
                                            name: r.mentorName!,
                                            size: 24),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                              [
                                                r.mentorName!,
                                                if (r.mentor?.university != null)
                                                  r.mentor!.university!,
                                              ].join(' · '),
                                              style: TextStyle(
                                                  color: colors.deepPlum,
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600)),
                                        ),
                                      ]),
                                    ],
                                  ]),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
            ),
          ),
        ],
      )),
    );
  }
}
