import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/repositories/learning_insights_repository.dart';
import '../../../../core/widgets/prep_skeleton.dart';
import '../../../ai_mentor/presentation/widgets/prep_markdown_math_view.dart';
import '../../../../core/widgets/page_width.dart';

/// Runs one v2 practice session (topic, subject or mixed) and shows the result
/// with the right answers and explanations.
class FocusedPracticeScreen extends StatefulWidget {
  final Map<String, dynamic> request;
  final String title;
  final LearningInsightsRepository? repository;

  const FocusedPracticeScreen(
      {super.key, required this.request, required this.title, this.repository});

  @override
  State<FocusedPracticeScreen> createState() => _FocusedPracticeScreenState();
}

class _FocusedPracticeScreenState extends State<FocusedPracticeScreen> {
  late final LearningInsightsRepository _repo =
      widget.repository ?? LearningInsightsRepository();
  PracticeSession? _session;
  PracticeSession? _result;
  late List<int> _answers;
  late List<int> _ms;
  int _index = 0;
  bool _loading = true;
  bool _submitting = false;
  String? _error;
  final Stopwatch _clock = Stopwatch();

  @override
  void initState() {
    super.initState();
    _start();
  }

  Future<void> _start() async {
    final s = await _repo.startPractice(widget.request);
    if (!mounted) return;
    setState(() {
      _session = s;
      _answers = List.filled(s?.items.length ?? 0, 0);
      _ms = List.filled(s?.items.length ?? 0, 0);
      _error = s == null
          ? 'No practice questions are available for this yet.'
          : null;
      _loading = false;
    });
    _clock.start();
  }

  void _lap() {
    _ms[_index] += _clock.elapsedMilliseconds;
    _clock.reset();
  }

  Future<void> _submit() async {
    _lap();
    setState(() => _submitting = true);
    final r = await _repo.submitPractice(_session!.id, _answers, _ms);
    if (!mounted) return;
    setState(() {
      _result = r;
      _submitting = false;
      if (r == null) _error = "Couldn't submit. Check your connection and try again.";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        leading: IconButton(
            icon: const Icon(Icons.close), onPressed: () => context.pop()),
      ),
      body: PageWidth(child: _loading
          ? const PrepPageSkeleton(cardCount: 1)
          : _result != null
              ? _resultView(context)
              : _session == null || _session!.items.isEmpty
                  ? Center(child: Text(_error ?? 'Nothing to practise.'))
                  : _questionView(context)),
    );
  }

  Widget _questionView(BuildContext context) {
    final items = _session!.items;
    final item = items[_index];
    final last = _index == items.length - 1;
    return Column(
      children: [
        LinearProgressIndicator(value: (_index + 1) / items.length),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Question ${_index + 1} of ${items.length}',
                  style: Theme.of(context).textTheme.labelMedium),
              const SizedBox(height: 8),
              _rich(context, item.stem),
              const SizedBox(height: 16),
              for (final o in item.options)
                Card(
                  color: _answers[_index] == o.pos
                      ? Theme.of(context).colorScheme.primaryContainer
                      : null,
                  child: ListTile(
                    leading: CircleAvatar(
                        radius: 14,
                        child: Text(String.fromCharCode(64 + o.pos),
                            style: const TextStyle(fontSize: 13))),
                    title: _rich(context, o.body),
                    onTap: () => setState(() => _answers[_index] = o.pos),
                  ),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_error!,
                      style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ),
            ],
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              if (_index > 0)
                OutlinedButton(
                    onPressed: () => setState(() {
                          _lap();
                          _index--;
                        }),
                    child: const Text('Back')),
              const Spacer(),
              FilledButton(
                onPressed: _submitting
                    ? null
                    : last
                        ? _submit
                        : () => setState(() {
                              _lap();
                              _index++;
                            }),
                child: Text(last
                    ? (_submitting ? 'Submitting…' : 'Finish')
                    : _answers[_index] == 0
                        ? 'Skip'
                        : 'Next'),
              ),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _resultView(BuildContext context) {
    final r = _result!;
    final items = _session!.items;
    final total = items.length;
    final correct = r.correct ?? 0;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: Text('$correct / $total',
              style: Theme.of(context)
                  .textTheme
                  .displaySmall
                  ?.copyWith(fontWeight: FontWeight.bold)),
        ),
        Center(
            child: Text('${r.wrong ?? 0} wrong · ${r.skipped ?? 0} skipped')),
        const SizedBox(height: 8),
        const Center(
            child: Text('Your mistakes were added to the mistake vault.',
                style: TextStyle(fontSize: 13))),
        const SizedBox(height: 16),
        for (final rv in r.review) _reviewCard(context, items, rv),
        const SizedBox(height: 16),
        FilledButton(
            onPressed: () => context.pop(), child: const Text('Back to my plan')),
      ],
    );
  }

  Widget _reviewCard(
      BuildContext context, List<PracticeItem> items, PracticeReview rv) {
    final item = items.firstWhere((i) => i.position == rv.position,
        orElse: () => items[rv.position - 1]);
    final ok = rv.correctOption != null && rv.chosen == rv.correctOption;
    String letter(int p) => p == 0 ? '—' : String.fromCharCode(64 + p);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(ok ? Icons.check_circle : Icons.cancel,
                  color: ok ? Colors.green : Colors.redAccent, size: 18),
              const SizedBox(width: 6),
              Text('Q${rv.position}  ·  you: ${letter(rv.chosen)}'
                  '${rv.correctOption != null ? '  ·  answer: ${letter(rv.correctOption!)}' : '  ·  answer shown after the live exam closes'}'),
            ]),
            const SizedBox(height: 6),
            _rich(context, item.stem),
            if (!ok && (rv.explanation ?? '').isNotEmpty) ...[
              const SizedBox(height: 6),
              _rich(context, rv.explanation!),
            ],
          ],
        ),
      ),
    );
  }
}

/// Markdown + LaTeX text (stems, options, explanations).
Widget _rich(BuildContext context, String text) => PrepMarkdownMathView(
    data: text, baseStyle: Theme.of(context).textTheme.bodyMedium ?? const TextStyle());
