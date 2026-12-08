import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/pantomime_word_book.dart';

/// Round lengths offered on the setup screen, in seconds.
const List<int> kPantomimeRoundOptions = [30, 60, 90];

/// Where the game currently is in its flow.
enum PantomimePhase {
  /// Waiting for the next team to take the device and press start.
  ready,

  /// A team is acting; the timer is running.
  playing,

  /// Time is up; the round score board is shown.
  roundEnded,

  /// Every team has played; the winner is shown.
  finished,
}

/// Settings chosen on the setup screen.
@immutable
class PantomimeSettings {
  const PantomimeSettings({
    required this.teamNames,
    required this.roundSeconds,
  });

  final List<String> teamNames;
  final int roundSeconds;
}

/// Per-team running total and the result of the most recent turn.
class PantomimeTeam {
  PantomimeTeam(this.name);

  final String name;
  int score = 0;
  int lastRoundScore = 0;
}

/// State machine for one full game: each team takes a single timed turn.
class PantomimeGame extends ChangeNotifier {
  PantomimeGame(this.settings, this._book)
    : teams = settings.teamNames.map(PantomimeTeam.new).toList() {
    _deck = _book.shuffled();
  }

  final PantomimeSettings settings;
  final PantomimeWordBook _book;

  final List<PantomimeTeam> teams;

  PantomimePhase phase = PantomimePhase.ready;
  int currentTeamIndex = 0;
  int remainingSeconds = 0;
  int roundScore = 0;
  PantomimeWord? currentWord;

  List<PantomimeWord> _deck = const [];
  Timer? _timer;

  PantomimeTeam get currentTeam => teams[currentTeamIndex];

  int get roundSeconds => settings.roundSeconds;

  bool get isLastTeam => currentTeamIndex == teams.length - 1;

  /// Teams with the highest score; more than one on a draw.
  List<PantomimeTeam> get winners {
    final best = teams.map((t) => t.score).reduce((a, b) => a > b ? a : b);
    return teams.where((t) => t.score == best).toList();
  }

  /// Starts the current team's turn and the countdown.
  void beginRound() {
    if (phase != PantomimePhase.ready) return;
    phase = PantomimePhase.playing;
    remainingSeconds = roundSeconds;
    _drawWord();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    notifyListeners();
  }

  /// Awards a point and moves to the next card.
  void markCorrect() {
    if (phase != PantomimePhase.playing) return;
    roundScore++;
    _drawWord();
    notifyListeners();
  }

  /// Moves to the next card without a point.
  void skipWord() {
    if (phase != PantomimePhase.playing) return;
    _drawWord();
    notifyListeners();
  }

  /// Ends the turn early and banks the round score.
  void endRound() {
    if (phase != PantomimePhase.playing) return;
    _closeRound();
  }

  /// Advances to the next team, or to the winner screen after the last one.
  void nextRound() {
    if (phase != PantomimePhase.roundEnded) return;
    currentTeamIndex++;
    roundScore = 0;
    currentWord = null;
    if (currentTeamIndex >= teams.length) {
      phase = PantomimePhase.finished;
    } else {
      phase = PantomimePhase.ready;
    }
    notifyListeners();
  }

  /// Resets scores so the same teams can play again.
  void restart() {
    _timer?.cancel();
    _deck = _book.shuffled();
    for (final team in teams) {
      team
        ..score = 0
        ..lastRoundScore = 0;
    }
    currentTeamIndex = 0;
    remainingSeconds = 0;
    roundScore = 0;
    currentWord = null;
    phase = PantomimePhase.ready;
    notifyListeners();
  }

  void _tick() {
    remainingSeconds--;
    if (remainingSeconds <= 0) {
      _closeRound();
    } else {
      notifyListeners();
    }
  }

  void _closeRound() {
    _timer?.cancel();
    _timer = null;
    remainingSeconds = 0;
    currentTeam
      ..score += roundScore
      ..lastRoundScore = roundScore;
    phase = PantomimePhase.roundEnded;
    notifyListeners();
  }

  void _drawWord() {
    if (_deck.isEmpty) {
      _deck = _book.shuffled(notFirst: currentWord);
    }
    currentWord = _deck.removeLast();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
