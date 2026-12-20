import 'dart:async';

/// Saves answers shortly after they change and keeps trying until the server
/// has them. [save] sends the current answers and says whether it worked.
class AnswerAutosaver {
  AnswerAutosaver(this.save);

  final Future<bool> Function() save;

  Timer? _timer;
  int _edits = 0;
  int _savedEdits = 0;
  int _failures = 0;
  bool _saving = false;
  bool _closed = false;

  bool get hasUnsaved => _edits != _savedEdits;

  void changed() {
    _edits++;
    _schedule(const Duration(seconds: 2));
  }

  /// Leaving the exam: one last try for anything the server does not have.
  void close() {
    _closed = true;
    unawaited(_flush());
  }

  void _schedule(Duration delay) {
    _timer?.cancel();
    if (!_closed) _timer = Timer(delay, _flush);
  }

  Future<void> _flush() async {
    _timer?.cancel();
    // One save at a time, so an older one cannot overwrite a newer one.
    if (_saving || !hasUnsaved) return;
    _saving = true;
    final sending = _edits;
    final lastTry = _closed;
    var saved = false;
    try {
      saved = await save();
    } catch (_) {}
    _saving = false;
    if (saved) {
      _savedEdits = sending;
      _failures = 0;
    } else {
      _failures++;
    }
    if (!hasUnsaved) return;
    if (_closed) {
      if (!lastTry) await _flush();
      return;
    }
    final wait = saved ? 2 : 5 * (1 << (_failures - 1).clamp(0, 3));
    _schedule(Duration(seconds: wait));
  }
}
