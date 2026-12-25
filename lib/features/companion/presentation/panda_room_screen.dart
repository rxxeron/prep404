import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/utils/dhaka_time.dart';
import '../../../core/repositories/exam_repository.dart';
import '../../../core/repositories/v2_redesign_repository.dart';
import '../../../core/theme/redesign_tokens.dart';
import '../../../core/widgets/redesign_components.dart';
import '../data/companion.dart';
import '../data/panda_catalog.dart';
import '../data/panda_events.dart';
import '../data/panda_look.dart';
import '../data/panda_sync.dart';
import 'panda_frame.dart';
import 'panda_frame_api.dart';
import 'panda_still.dart';

enum _Panel { home, decorate, rooms, moves }

/// The panda's own screen: it can be stroked, poked and spun, and the learner
/// chooses what it wears and where it lives.
class PandaRoomScreen extends StatefulWidget {
  final V2RedesignRepository? repository;

  /// Reads the best streak; the learner's own by default.
  final Future<int> Function()? bestStreak;

  const PandaRoomScreen({super.key, this.repository, this.bestStreak});

  static Future<void> open(BuildContext context,
          {V2RedesignRepository? repository}) =>
      Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
          builder: (_) => PandaRoomScreen(repository: repository)));

  @override
  State<PandaRoomScreen> createState() => _PandaRoomScreenState();
}

class _PandaRoomScreenState extends State<PandaRoomScreen> {
  late final _repo = widget.repository ?? V2RedesignRepository();
  _Panel _panel = _Panel.home;
  PandaDay? _day;
  PandaCatalog? _catalog;
  bool _catalogFailed = false;
  int _best = PandaLook.bestStreak;
  Set<String> _owned = PandaLook.owned;
  List<PandaEvent> _events = const [];
  PandaLook _look = PandaLook.saved.value;
  String? _place;
  PandaSend? _send;
  bool _live = false;

  /// The live panda stopped; only its picture is left.
  bool _stopped = false;
  int _attempt = 0;

  /// Which of the touches to try is shown.
  int _tip = DateTime.now().day;

  /// How to earn the locked thing that was tapped last.
  String? _hint;

  @override
  void initState() {
    super.initState();
    Companion.changes.addListener(_pandaChanged);
    unawaited(_loadDay());
    unawaited(_loadBest());
    unawaited(_loadGiven());
    unawaited(_loadCatalog());
  }

  @override
  void dispose() {
    Companion.changes.removeListener(_pandaChanged);
    super.dispose();
  }

  void _pandaChanged() {
    if (Companion.isOn || !mounted) return;
    // Straight away, also from Decorate; an unsaved look is simply dropped.
    final route = ModalRoute.of(context);
    if (route != null && route.isActive)
      Navigator.of(context).removeRoute(route);
  }

  Future<void> _loadDay() async {
    final today = await _repo.fetchToday();
    if (!mounted || today.day.isEmpty) return;
    setState(() => _day = PandaDay(
          streak: today.streak.current,
          doneMinutes: today.goal.doneMinutes,
          goalMinutes: today.goal.dailyMinutes,
          due: today.review.due,
        ));
    _keepBest(today.streak.current);
    _send?.call(_day!.toMessage());
  }

  Future<void> _loadBest() async {
    final read = widget.bestStreak ?? _readBest;
    try {
      _keepBest(await read());
    } catch (_) {}
  }

  Future<void> _loadGiven() async {
    final before = PandaLook.saved.value;
    final json = await PandaSync.fetch(_repo);
    if (!mounted) return;
    // Chosen on another device; what is being tried on here stays.
    if (_look == before && PandaLook.saved.value != before) {
      final ids = _catalog?.ids;
      final look = PandaLook.saved.value;
      _wear(ids == null ? look : look.only(ids), happy: false);
    }
    if (json == null) return;
    final given = PandaGiven.read(json);
    PandaLook.keepOwned(given.owned);
    PandaLook.markSeen([
      for (final e in given.events)
        if (e.done) e.id
    ]);
    setState(() {
      _owned = given.owned;
      _events = given.events;
      _hint = null;
    });
  }

  static Future<int> _readBest() async {
    final data = await ExamRepository().fetchUserStreakDetails();
    final streak = data?['streak'];
    final best = streak is Map ? streak['highestStreak'] : null;
    return best is num ? best.toInt() : 0;
  }

  /// What was earned once stays earned.
  void _keepBest(int days) {
    if (!mounted) return;
    final best = PandaLook.keepBestStreak(days);
    if (best == _best) return;
    setState(() {
      _best = best;
      // It named the old best, and its thing may be earned now.
      _hint = null;
    });
  }

  Future<void> _loadCatalog() async {
    setState(() => _catalogFailed = false);
    final catalog = await PandaCatalog.fetch();
    if (!mounted) return;
    setState(() {
      _catalog = catalog;
      _catalogFailed = catalog == null;
      if (catalog != null) _look = _look.only(catalog.ids);
    });
  }

  void _wear(PandaLook look, {bool happy = true}) {
    setState(() {
      _look = look;
      _hint = null;
    });
    _send?.call(look.toMessage());
    if (happy) _send?.call({'type': 'react', 'event': 'new_look'});
  }

  void _show(_Panel panel) {
    // Leaving Decorate or Rooms without saving puts the old look back.
    if ((_panel == _Panel.decorate || _panel == _Panel.rooms) &&
        _look != PandaLook.saved.value) {
      _wear(PandaLook.saved.value, happy: false);
    }
    setState(() {
      _panel = panel;
      _hint = null;
    });
  }

  void _tryAgain() => setState(() {
        _attempt++;
        _stopped = false;
      });

  void _save() {
    unawaited(PandaSync.save(_repo, _look));
    setState(() {
      _panel = _Panel.home;
      _hint = null;
    });
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
          content: Text(context.tr('Saved. Your panda looks great!',
              'সেভ হয়েছে। তোমার পান্ডাকে দারুণ লাগছে!'))));
  }

  String _date(String key) =>
      DhakaTime.day(key, bangla: AppStrings.of(context).isBangla);

  void _tellHow(PandaThing thing) {
    if (thing.isSoon) {
      setState(() => _hint = context.tr(
          '${thing.en}: opens on ${_date(thing.opens!)}.',
          '${thing.bn}: ${_date(thing.opens!)} খুলবে।'));
      return;
    }
    final event = _eventFor(thing.id);
    setState(() => _hint = event != null
        ? context.tr('${thing.en}: finish ${event.en} to win it.',
            '${thing.bn}: ${event.bn} শেষ করলে পাবে।')
        : context.tr(
            '${thing.en}: study ${thing.days} days in a row to earn it. Your best is $_best.',
            '${thing.bn}: টানা ${thing.days} দিন পড়লে পাবে। তোমার সেরা $_best দিন।'));
  }

  PandaEvent? _eventFor(String thing) {
    for (final e in _events) {
      if (e.prize == thing) return e;
    }
    return null;
  }

  /// Things of events that do not run now, and gifts, only show to who has them.
  Iterable<PandaThing> _offered(PandaThingKind kind) =>
      _catalog?.of(kind).where((t) =>
          !t.given || _owned.contains(t.id) || _eventFor(t.id) != null) ??
      const [];

  void _tryOn(PandaThing prize) {
    _show(prize.kind == PandaThingKind.room || prize.isFurniture
        ? _Panel.rooms
        : _Panel.decorate);
    _send?.call({'type': 'react', 'event': 'prize_won'});
    if (prize.kind == PandaThingKind.room) {
      _wear(_look.inRoom(prize.id), happy: false);
    } else if (!_look.has(prize.id)) {
      _wear(_look.toggle(prize.place, prize.id), happy: false);
    }
  }

  void _onOpen(PandaSend send) => _send = send;

  void _onReady() {
    if (_day != null) _send?.call(_day!.toMessage());
    _send?.call(_look.toMessage());
    setState(() {
      _live = true;
      _stopped = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = RedesignColors.of(context);
    final title = switch (_panel) {
      _Panel.home => context.tr('Your panda', 'তোমার পান্ডা'),
      _Panel.decorate => context.tr('Decorate', 'সাজাও'),
      _Panel.rooms => context.tr('Rooms', 'ঘর'),
      _Panel.moves => context.tr('Moves', 'কসরত'),
    };
    return PopScope(
      canPop: _panel == _Panel.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _show(_Panel.home);
      },
      child: Scaffold(
        backgroundColor: c.bgPage,
        appBar: RedesignAppBar(
          title: title,
          onBack: () => _panel == _Panel.home
              ? Navigator.of(context).pop()
              : _show(_Panel.home),
        ),
        body: SafeArea(
          child: LayoutBuilder(builder: (context, box) {
            final wide = box.maxWidth >= 760;
            final stage = _PandaStage(
              key: ValueKey(_attempt),
              mood: _day?.mood ?? PandaMood.happy,
              look: _look,
              wall: _catalog?.find(_look.room)?.wall,
              onOpen: _onOpen,
              onReady: _onReady,
              onLost: () => setState(() {
                _live = false;
                _stopped = true;
              }),
            );
            final panel = _panelFor(c);
            if (wide) {
              return Row(children: [
                Expanded(child: stage),
                SizedBox(width: 400, child: panel),
              ]);
            }
            final share = _panel == _Panel.home ? .62 : .42;
            return Column(children: [
              SizedBox(height: box.maxHeight * share, child: stage),
              Expanded(child: panel),
            ]);
          }),
        ),
      ),
    );
  }

  Widget _panelFor(RedesignColors c) => switch (_panel) {
        _Panel.home => _homePanel(c),
        _Panel.decorate => _things(
            c,
            [..._offered(PandaThingKind.outfit).where((t) => !t.isFurniture)],
            footer: _saveButton(context.tr('Save this look', 'এই সাজ সেভ করো')),
          ),
        _Panel.rooms => _things(
            c,
            [
              ..._offered(PandaThingKind.room),
              ..._offered(PandaThingKind.outfit).where((t) => t.isFurniture),
            ],
            footer: _saveButton(context.tr('Save this room', 'এই ঘর সেভ করো')),
          ),
        _Panel.moves => _things(c, [..._offered(PandaThingKind.move)]),
      };

  Widget _saveButton(String label) => RedesignButton(
        label: label,
        onPressed: _look == PandaLook.saved.value ? null : _save,
      );

  /// What the live panda does when it is touched. It is more fun to find out,
  /// so only one is told at a time; a tap shows the next.
  Widget _touchTip(RedesignColors c) {
    final tips = [
      context.tr(
          'Press and hold it for a big hug.', 'চেপে ধরে রাখো, আদর পাবে।'),
      context.tr('Tap it twice, quickly.', 'তাড়াতাড়ি দুবার ছুঁয়ে দাও।'),
      context.tr('Flick up, and it jumps.', 'উপরের দিকে টান দাও, লাফ দেবে।'),
      context.tr(
          'Flick down, and it hides.', 'নিচের দিকে টান দাও, লুকিয়ে পড়বে।'),
      context.tr('Spin it fast and see.', 'জোরে ঘুরিয়ে দেখো কী হয়।'),
      context.tr('Stroke its head slowly.', 'আস্তে মাথায় হাত বুলিয়ে দাও।'),
      context.tr('Poke it again and again.', 'বারবার খোঁচা দিয়ে দেখো।'),
    ];
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => setState(() => _tip++),
        borderRadius: BorderRadius.circular(RedesignRadii.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(children: [
            Icon(Icons.touch_app_outlined, size: 20, color: c.textLink),
            const SizedBox(width: RedesignSpacing.s8),
            Expanded(
              child: Text(tips[_tip % tips.length],
                  style: RedesignTypography.bodyCaption(c.textSecondary)),
            ),
            Icon(Icons.refresh_rounded, size: 18, color: c.textMuted),
          ]),
        ),
      ),
    );
  }

  Widget _homePanel(RedesignColors c) {
    final day = _day;
    return ListView(
      padding: const EdgeInsets.all(RedesignSpacing.s20),
      children: [
        if (day != null) ...[
          Row(children: [
            Expanded(
              child: Text(
                switch (day.mood) {
                  PandaMood.sleepy =>
                    context.tr('A bit sleepy', 'একটু ঘুম ঘুম'),
                  PandaMood.happy => context.tr('Happy', 'খুশি'),
                  PandaMood.glowing =>
                    context.tr('Full of energy', 'দারুণ চনমনে'),
                },
                style: RedesignTypography.labelButton(c.textPrimary),
              ),
            ),
            Text(
              context.tr('Energy ${day.energy}', 'এনার্জি ${day.energy}'),
              style: RedesignTypography.bodyCaption(c.textSecondary),
            ),
          ]),
          const SizedBox(height: RedesignSpacing.s8),
          RedesignProgressBar(value: day.energy / 100),
          const SizedBox(height: RedesignSpacing.s8),
          Text(
            context.tr('Studying fills its energy, right or wrong.',
                'পড়লেই ওর এনার্জি বাড়ে, উত্তর ঠিক হোক বা ভুল।'),
            style: RedesignTypography.bodyCaption(c.textMuted),
          ),
          const SizedBox(height: RedesignSpacing.s16),
        ],
        Row(children: [
          Expanded(
            child: RedesignButton(
              label: context.tr('Decorate', 'সাজাও'),
              onPressed: () => _show(_Panel.decorate),
            ),
          ),
          const SizedBox(width: RedesignSpacing.s12),
          Expanded(
            child: RedesignButton(
              label: context.tr('Rooms', 'ঘর'),
              onPressed: () => _show(_Panel.rooms),
            ),
          ),
        ]),
        // It explains why the buttons below it are off.
        if (_stopped) ...[
          const SizedBox(height: RedesignSpacing.s12),
          _stoppedNote(c),
        ],
        const SizedBox(height: RedesignSpacing.s12),
        Row(children: [
          Expanded(
            child: RedesignButton(
              label: context.tr('Moves', 'কসরত'),
              variant: RedesignButtonVariant.secondary,
              // A picture cannot show a move.
              onPressed: _live ? () => _show(_Panel.moves) : null,
            ),
          ),
          if (_catalog?.find('munch') != null) ...[
            const SizedBox(width: RedesignSpacing.s12),
            Expanded(
              child: RedesignButton(
                label: context.tr('Give a treat', 'খাবার দাও'),
                variant: RedesignButtonVariant.secondary,
                onPressed: _live
                    ? () => _send?.call({'type': 'react', 'event': 'treat'})
                    : null,
              ),
            ),
          ],
        ]),
        if (_live && _catalog?.find('munch') != null) ...[
          const SizedBox(height: RedesignSpacing.s8),
          _touchTip(c),
        ],
        for (final e in _events)
          // Its picture and name come with the content; without them there is
          // nothing to win.
          if (_catalog?.find(e.prize) case final prize?) ...[
            const SizedBox(height: RedesignSpacing.s16),
            _eventCard(c, e, prize),
          ],
      ],
    );
  }

  Widget _eventCard(RedesignColors c, PandaEvent e, PandaThing prize) {
    final left = e.daysLeft <= 1
        ? context.tr('Last day', 'আজই শেষ দিন')
        : context.tr('${e.daysLeft} days left', 'আর ${e.daysLeft} দিন');
    final won = _owned.contains(prize.id);
    return Container(
      padding: const EdgeInsets.all(RedesignSpacing.s16),
      decoration: BoxDecoration(
        color: c.surfaceCard,
        borderRadius: BorderRadius.circular(RedesignRadii.md),
        border: Border.all(color: won ? c.actionPrimary : c.borderDefault),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          SizedBox(width: 56, height: 56, child: _picture(c, prize)),
          const SizedBox(width: RedesignSpacing.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr(e.en, e.bn),
                    style: RedesignTypography.labelButton(c.textPrimary)),
                Text(
                  won
                      ? context.tr('You won: ${prize.en}', 'জিতেছ: ${prize.bn}')
                      : context.tr('Win: ${prize.en}', 'পুরস্কার: ${prize.bn}'),
                  style: RedesignTypography.bodyCaption(c.textSecondary),
                ),
                if (!won)
                  Text(left,
                      style: RedesignTypography.bodyCaption(c.textMuted)),
              ],
            ),
          ),
        ]),
        const SizedBox(height: RedesignSpacing.s12),
        if (won)
          prize.kind == PandaThingKind.move
              ? Text(
                  context.tr('Find it in Moves.', 'কসরতে গেলে পাবে।'),
                  style: RedesignTypography.bodyCaption(c.textSecondary),
                )
              : RedesignButton(
                  label: context.tr('Try it on', 'পরিয়ে দেখো'),
                  variant: RedesignButtonVariant.secondary,
                  onPressed: () => _tryOn(prize),
                )
        else
          for (final (i, t) in e.tasks.indexed) ...[
            if (i > 0) const SizedBox(height: RedesignSpacing.s8),
            MergeSemantics(
              child: Row(children: [
                Expanded(
                  child: Text(
                    switch (t.count) {
                      'questions' =>
                        context.tr('Answer questions', 'প্রশ্নের উত্তর দাও'),
                      'reviews' =>
                        context.tr('Review cards', 'রিভিউ কার্ড দেখো'),
                      _ => context.tr(
                          'Days you meet your goal', 'লক্ষ্য পূরণের দিন'),
                    },
                    style: RedesignTypography.bodyCaption(c.textPrimary),
                  ),
                ),
                const SizedBox(width: RedesignSpacing.s8),
                Text(
                    context.tr('${t.done} of ${t.goal}', '${t.done}/${t.goal}'),
                    style: RedesignTypography.bodyCaption(c.textSecondary)),
              ]),
            ),
            const SizedBox(height: 4),
            RedesignProgressBar(value: t.done / t.goal),
          ],
      ]),
    );
  }

  Widget _picture(RedesignColors c, PandaThing t) => Image.network(
        Companion.thumbUrl(t.id),
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        errorBuilder: (_, __, ___) => Icon(
            t.kind == PandaThingKind.room
                ? Icons.home_outlined
                : Icons.checkroom_rounded,
            size: 40,
            color: c.textMuted),
      );

  /// Why only a picture is left, so Moves and touching do nothing.
  Widget _stoppedNote(RedesignColors c) {
    final calm = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            calm
                ? context.tr(
                    'Your panda keeps still while your device is set to reduce motion.',
                    'ডিভাইসে কম নড়াচড়া চালু আছে, তাই পান্ডা এখন স্থির।')
                : context.tr(
                    'Your device was too busy to move the panda, so this is its picture.',
                    'ডিভাইস ব্যস্ত ছিল, তাই এখন পান্ডার ছবি দেখাচ্ছে।'),
            style: RedesignTypography.bodyCaption(c.textSecondary),
          ),
          if (!calm)
            TextButton(
              onPressed: _tryAgain,
              style: TextButton.styleFrom(
                padding: EdgeInsets.zero,
                minimumSize: const Size(48, 48),
                foregroundColor: c.textLink,
              ),
              child: Text(context.tr('Try again', 'আবার চেষ্টা করো')),
            ),
        ],
      ),
    );
  }

  String _placeName(String place) => switch (place) {
        'head' => context.tr('Head', 'মাথা'),
        'face' => context.tr('Face', 'মুখ'),
        'ears' => context.tr('Ears', 'কান'),
        'scarf' => context.tr('Scarf', 'স্কার্ফ'),
        'hand' => context.tr('Hand', 'হাত'),
        'back' => context.tr('Back', 'পিঠ'),
        'room' => context.tr('Room', 'ঘর'),
        'left' => context.tr('Left side', 'বাঁ পাশ'),
        'right' => context.tr('Right side', 'ডান পাশ'),
        'wall' => context.tr('On the wall', 'দেয়ালে'),
        _ => context.tr('More', 'আরও'),
      };

  Widget _things(RedesignColors c, List<PandaThing> all, {Widget? footer}) {
    if (_catalog == null) {
      return Center(
        child: _catalogFailed
            ? RedesignRetry(
                title: context.tr('Couldn’t load your panda’s things',
                    'পান্ডার জিনিসগুলো আনা গেল না'),
                message: context.tr('Check your connection and try again.',
                    'ইন্টারনেট সংযোগ দেখে আবার চেষ্টা করো।'),
                action: context.tr('Try again', 'আবার চেষ্টা করো'),
                onRetry: _loadCatalog,
              )
            : CircularProgressIndicator(color: c.actionPrimary),
      );
    }
    String placeOf(PandaThing t) =>
        t.kind == PandaThingKind.room ? 'room' : t.place;
    final isMoves = _panel == _Panel.moves;
    final places =
        isMoves ? const <String>{} : {for (final t in all) placeOf(t)};
    final place = places.contains(_place) ? _place : null;
    final shown = [
      for (final t in all)
        if (place == null || placeOf(t) == place) t
    ];
    return Column(children: [
      if (places.length > 1)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: Row(children: [
            for (final p in [null, ...places])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label:
                      Text(p == null ? context.tr('All', 'সব') : _placeName(p)),
                  selected: p == place,
                  showCheckmark: false,
                  selectedColor: c.surfaceHero,
                  labelStyle: RedesignTypography.bodyCaption(
                      p == place ? c.textOnDark : c.textPrimary),
                  onSelected: (_) => setState(() => _place = p),
                ),
              ),
          ]),
        ),
      Expanded(
        child: GridView.builder(
          padding: const EdgeInsets.all(RedesignSpacing.s16),
          gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 130,
            mainAxisExtent:
                isMoves ? 84 : 104 + MediaQuery.textScalerOf(context).scale(42),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
          ),
          itemCount: shown.length,
          itemBuilder: (_, i) => _tile(c, shown[i]),
        ),
      ),
      if (_stopped)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: _stoppedNote(c),
        ),
      if (_hint != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Semantics(
            liveRegion: true,
            child: Text(_hint!,
                style: RedesignTypography.bodyCaption(c.textPrimary)),
          ),
        ),
      if (footer != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: footer,
        ),
    ]);
  }

  Widget _tile(RedesignColors c, PandaThing t) {
    final earned = t.isEarned(_best, _owned);
    final on = t.kind != PandaThingKind.move && _look.has(t.id);
    final note = !earned
        ? t.isSoon
            ? context.tr('From ${_date(t.opens!)}', '${_date(t.opens!)} থেকে')
            : t.given
                ? context.tr('Event prize', 'ইভেন্টের পুরস্কার')
                : context.tr('${t.days}-day streak', '${t.days} দিনের স্ট্রিক')
        : switch (t.kind) {
            PandaThingKind.move => context.tr('Tap to see', 'দেখতে ছুঁয়ে দাও'),
            PandaThingKind.room when on =>
              context.tr('Living here', 'এখানেই থাকে'),
            PandaThingKind.room when t.closes != null => context.tr(
                'Until ${_date(t.closes!)}', '${_date(t.closes!)} পর্যন্ত'),
            PandaThingKind.outfit when on && t.isFurniture =>
              context.tr('In the room', 'ঘরে আছে'),
            PandaThingKind.outfit when on => context.tr('Wearing', 'পরে আছে'),
            _ => context.tr('Yours', 'তোমার'),
          };
    return Semantics(
      button: true,
      selected: on,
      child: Material(
        color: on ? c.surfacePrimarySoft : c.surfaceCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(RedesignRadii.md),
          side: BorderSide(
              color: on ? c.actionPrimary : c.borderDefault, width: on ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () {
            if (!earned) return _tellHow(t);
            switch (t.kind) {
              case PandaThingKind.move:
                _send?.call({'type': 'play', 'id': t.id});
              case PandaThingKind.room:
                _wear(_look.inRoom(t.id), happy: false);
              case PandaThingKind.outfit:
                _wear(_look.toggle(t.place, t.id), happy: !t.isFurniture);
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (t.kind != PandaThingKind.move)
                  Expanded(
                    child: Opacity(
                      opacity: earned ? 1 : .4,
                      child: _picture(c, t),
                    ),
                  ),
                Text(
                  context.tr(t.en, t.bn),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: RedesignTypography.bodyCaption(
                      earned ? c.textPrimary : c.textSecondary),
                ),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  if (!earned) ...[
                    Icon(Icons.lock_outline_rounded,
                        size: 12, color: c.textMuted),
                    const SizedBox(width: 3),
                  ],
                  Flexible(
                    child: Text(
                      note,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: RedesignTypography.bodyCaption(
                              on ? c.textLink : c.textMuted)
                          .copyWith(fontSize: 11),
                    ),
                  ),
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The live panda in its room, or its picture on a plain wall.
class _PandaStage extends StatefulWidget {
  final PandaMood mood;
  final PandaLook look;

  /// The wall of its room; the study room's until the content is here.
  final int? wall;
  final void Function(PandaSend send) onOpen;
  final VoidCallback onReady;
  final VoidCallback onLost;

  const _PandaStage({
    super.key,
    required this.mood,
    required this.look,
    this.wall,
    required this.onOpen,
    required this.onReady,
    required this.onLost,
  });

  @override
  State<_PandaStage> createState() => _PandaStageState();
}

class _PandaStageState extends State<_PandaStage> {
  final GlobalKey _frameKey = GlobalKey();
  bool _ready = false;

  /// Always tried here, also when Home shows the picture for today.
  bool _failed = false;
  bool _calm = false;
  Timer? _giveUp;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _calm = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (_calm) {
      // The live frame goes away; a later one has to get ready by itself.
      _giveUp?.cancel();
      _ready = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onLost();
      });
    }
  }

  @override
  void dispose() {
    _giveUp?.cancel();
    super.dispose();
  }

  void _lost() {
    if (!mounted || _failed) return;
    setState(() => _failed = true);
    widget.onLost();
  }

  void _onOpen(PandaSend send) {
    widget.onOpen(send);
    _giveUp?.cancel();
    _giveUp = Timer(const Duration(seconds: 25), () {
      if (!_ready) _lost();
    });
  }

  void _onMessage(Map<String, dynamic> message) {
    switch (message['type']) {
      case 'ready':
        _giveUp?.cancel();
        widget.onReady();
        setState(() => _ready = true);
      // A slow moment in this big picture says nothing about the small one on
      // Home, so it is not remembered.
      case 'slow' || 'failed':
        _lost();
    }
  }

  @override
  Widget build(BuildContext context) {
    final live = !_failed && !_calm && pandaFrameSupported;
    return ColoredBox(
      color: Color(widget.wall ?? 0xFFFBD9BD),
      child: Stack(fit: StackFit.expand, children: [
        if (!(live && _ready))
          Padding(
            padding: const EdgeInsets.all(24),
            child: PandaStill(
              pose: widget.mood.name,
              look: widget.look,
              label: context.tr('Your panda', 'তোমার পান্ডা'),
            ),
          ),
        if (live)
          PandaFrame(
            key: _frameKey,
            inRoom: true,
            onOpen: _onOpen,
            onMessage: _onMessage,
          ),
      ]),
    );
  }
}
