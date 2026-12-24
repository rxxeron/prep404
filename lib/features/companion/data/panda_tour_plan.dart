import '../../../core/repositories/app_bootstrap_repository.dart';
import 'companion.dart';

/// One thing the panda points at.
class PandaTourStep {
  /// The name of a [PandaTourTarget] on the screen.
  final String target;
  final String en;
  final String bn;

  const PandaTourStep(this.target, this.en, this.bn);
}

/// The tour of Home: at most four steps, shown once.
///
/// The public app-config key `panda.tour` replaces it without a release:
/// `{"id": "2027-01", "everyone": true, "steps": [{"target": "start",
/// "en": "…", "bn": "…"}]}`. A new `id` is shown once more, to new learners
/// only unless `everyone` is true; an empty `steps` turns the tour off.
class PandaTourPlan {
  final String id;
  final bool everyone;
  final List<PandaTourStep> steps;

  const PandaTourPlan(this.id, this.steps, {this.everyone = false});

  static const int maxSteps = 4;

  /// What Home has marked for the tour.
  static const Set<String> targets = {'start', 'goal', 'practice', 'streak'};

  static const PandaTourPlan builtIn = PandaTourPlan('1', [
    PandaTourStep(
        'start',
        'Start here each day. Your next practice is always ready.',
        'প্রতিদিন এখান থেকে শুরু করো। তোমার পরের অনুশীলন সবসময় তৈরি থাকে।'),
    PandaTourStep(
        'goal',
        'This is today’s goal. Fill it and I get full of energy!',
        'এটা আজকের লক্ষ্য। পূরণ করলে আমি চনমনে হয়ে উঠি!'),
    PandaTourStep('practice', 'Want something else? Pick any topic here.',
        'অন্য কিছু পড়তে চাও? এখান থেকে যেকোনো টপিক বেছে নাও।'),
    PandaTourStep(
        'streak',
        'Study every day to grow your streak. It teaches me new moves.',
        'প্রতিদিন পড়লে স্ট্রিক বাড়ে, আর আমি নতুন কসরত শিখি।'),
  ]);

  static PandaTourPlan get current =>
      read(AppBootstrapRepository().pandaTour) ?? builtIn;

  /// null when [raw] is missing or not a usable plan.
  static PandaTourPlan? read(Object? raw) {
    if (raw is! Map) return null;
    final id = raw['id'];
    final steps = raw['steps'];
    if (id == null || '$id'.isEmpty || steps is! List) return null;
    String words(Object? value) => value is String ? value.trim() : '';
    final good = [
      for (final s in steps.whereType<Map>())
        if (targets.contains(words(s['target'])) &&
            words(s['en']).isNotEmpty &&
            words(s['en']).length <= 140 &&
            words(s['bn']).length <= 140)
          PandaTourStep(words(s['target']), words(s['en']),
              words(s['bn']).isEmpty ? words(s['en']) : words(s['bn'])),
    ];
    if (steps.isNotEmpty && good.isEmpty) return null;
    return PandaTourPlan('$id', good.take(maxSteps).toList(),
        everyone: raw['everyone'] == true);
  }

  /// Shown because the learner asked, so it need not show by itself later.
  void markShown() => Companion.firstTime('tour', id);

  /// Whether to show it now; asking also marks it as shown.
  bool take({required bool newLearner}) =>
      Companion.isOn &&
      steps.isNotEmpty &&
      (newLearner || everyone) &&
      Companion.firstTime('tour', id);
}
