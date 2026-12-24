import '../../../core/repositories/v2_redesign_repository.dart';
import 'panda_look.dart';

/// Keeps the panda's look in the learner's account, so it is the same on every
/// phone and browser. The device keeps its own copy: a look chosen without a
/// connection is sent later.
class PandaSync {
  static bool _sending = false;

  /// Saves [look] here at once, and in the account as soon as it can.
  static Future<void> save(V2RedesignRepository repo, PandaLook look) {
    PandaLook.save(look);
    return _send(repo);
  }

  /// What the server says about the panda; also brings the look up to date.
  static Future<Map<String, dynamic>?> fetch(V2RedesignRepository repo) async {
    final asked = PandaLook.saves;
    final json = await repo.fetchPanda();
    // An older server says nothing about looks. And an answer from before the
    // learner saved here is out of date.
    if (json == null || !json.containsKey('look') || asked != PandaLook.saves) {
      return json;
    }
    final look = PandaLook.fromJson(json['look']);
    if (PandaLook.isUnsent ||
        (look == null && PandaLook.saved.value != const PandaLook())) {
      await _send(repo);
    } else if (look != null) {
      PandaLook.adopt(look);
    }
    return json;
  }

  static Future<void> _send(V2RedesignRepository repo) async {
    if (_sending || !PandaLook.hasAccount) return;
    _sending = true;
    try {
      // Once more when another look was saved meanwhile.
      while (true) {
        final saves = PandaLook.saves;
        final owner = PandaLook.owner;
        if (!await repo.savePandaLook(PandaLook.saved.value.toJson())) return;
        if (owner != PandaLook.owner) return;
        if (saves == PandaLook.saves) return PandaLook.markSent();
      }
    } finally {
      _sending = false;
    }
  }
}
