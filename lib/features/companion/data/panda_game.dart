import '../../../core/repositories/app_bootstrap_repository.dart';
import '../../../core/services/cache_service.dart';
import 'companion.dart';
import 'panda_moment.dart';

/// The short games with the panda, one after a finished practice session. The
/// games themselves are on the panda's page; here is what the app shows.
enum PandaGame {
  catchBall('catch'),
  seek('seek'),
  copy('copy');

  const PandaGame(this.id);
  final String id;

  /// A session has to be a real one before there is a game.
  static const minAnswers = 5;

  String get _bestKey => 'companion_best_$id';

  int get best => CacheService().read<int>(_bestKey) ?? 0;

  /// True when [score] beats the best one so far, which it then becomes.
  bool keep(int score) {
    if (score <= best) return false;
    CacheService().write(_bestKey, score);
    return true;
  }

  /// Not for a device that is too slow for the live panda, and not late at
  /// night, when the panda says to go to sleep. The public app-config key
  /// `feature.panda_games` = false turns them off for everyone.
  static bool offered({required int answered}) =>
      Companion.isOn &&
      !Companion.preferStill &&
      AppBootstrapRepository().arePandaGamesAllowed &&
      answered >= minAnswers &&
      !PandaMoment.isLate;
}

/// What the panda's page says during a game.
sealed class PandaGameNews {
  const PandaGameNews();

  /// null when [message] is not about a game, or not understood.
  static PandaGameNews? read(Map<String, dynamic> message) {
    if (message['type'] != 'game') return null;
    int count(String key) =>
        ((message[key] as Object?) is num ? message[key] as num : 0).toInt();
    return switch (message['on']) {
      'start' => const GameStarted(),
      'score' => GameScored(count('score')),
      'miss' => const GameMissed(),
      'show' => GameShows('${message['move']}'),
      'turn' => const GameYourTurn(),
      'over' => GameOver(count('score')),
      'none' => const GameUnavailable(),
      _ => null,
    };
  }
}

class GameStarted extends PandaGameNews {
  const GameStarted();
}

class GameScored extends PandaGameNews {
  final int score;
  const GameScored(this.score);
}

class GameMissed extends PandaGameNews {
  const GameMissed();
}

/// Copy me: the panda does [move] now.
class GameShows extends PandaGameNews {
  final String move;
  const GameShows(this.move);
}

class GameYourTurn extends PandaGameNews {
  const GameYourTurn();
}

class GameOver extends PandaGameNews {
  final int score;
  const GameOver(this.score);
}

class GameUnavailable extends PandaGameNews {
  const GameUnavailable();
}
