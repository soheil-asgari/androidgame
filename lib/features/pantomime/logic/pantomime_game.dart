import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/pantomime_word_book.dart';

/// Turn length per difficulty level, in seconds. Tune the values here.
const Map<int, int> kPantomimeLevelSeconds = {3: 40, 6: 60, 9: 80};

/// The longest possible turn, in seconds.
const int kPantomimeMaxSeconds = 80;

/// Speed bonus, as a percentage of the word's points, when the word is
/// guessed immediately. Tune the value here.
const int kPantomimeSpeedBonusMaxPercent = 50;

/// Bonus points for guessing with [remaining] of [total] seconds still left.
/// Linear: a full turn left gives the maximum bonus, no time left gives 0.
int speedBonus(int points, int remaining, int total) {
  if (total <= 0 || points <= 0 || remaining <= 0) return 0;
  final fraction = (remaining / total).clamp(0.0, 1.0);
  return (points * kPantomimeSpeedBonusMaxPercent / 100 * fraction).round();
}

/// Where the game currently is in its flow.
enum PantomimePhase {
  /// Waiting for the next team to take the device and press start.
  ready,

  /// A team is acting; the timer is running.
  playing,

  /// The turn is over; the round score board is shown.
  roundEnded,

  /// Every team has played; the winner is shown.
  finished,
}

/// Settings chosen in the setup dialog.
@immutable
class PantomimeSettings {
  const PantomimeSettings({required this.teamNames, this.roundCount = 1});

  final List<String> teamNames;

  /// How many times every team plays.
  final int roundCount;
}

/// Per-team running total and the result of the most recent turn.
class PantomimeTeam {
  PantomimeTeam(this.name);

  final String name;
  int score = 0;
  int lastRoundScore = 0;
}

/// State machine for one full game: each team takes a single timed turn
/// consisting of exactly one word.
class PantomimeGame extends ChangeNotifier {
  PantomimeGame(this.settings, this._book)
    : teams = settings.teamNames.map(PantomimeTeam.new).toList();

  final PantomimeSettings settings;
  final PantomimeWordBook _book;

  final List<PantomimeTeam> teams;

  /// Texts already shown in this game.
  final Set<String> _usedWords = {};

  PantomimePhase phase = PantomimePhase.ready;
  int currentTeamIndex = 0;

  /// Round number currently in progress, starting at 1.
  int roundNumber = 1;
  int remainingSeconds = 0;

  /// Points scored in the most recent turn (the word's level, or 0).
  int roundScore = 0;

  /// Speed-bonus part of [roundScore], for the round result screen.
  int roundSpeedBonus = 0;
  PantomimeWord? currentWord;

  /// Category chosen for the current turn.
  PantomimeCategory? currentCategory;

  /// Difficulty chosen for the current turn.
  int? currentLevel;

  List<PantomimeWord> _deck = const [];
  Timer? _timer;

  PantomimeTeam get currentTeam => teams[currentTeamIndex];

  /// Turn length for the chosen level, falling back to the longest turn.
  int get roundSeconds =>
      kPantomimeLevelSeconds[currentLevel ?? 9] ?? kPantomimeMaxSeconds;

  bool get isLastTeam => currentTeamIndex == teams.length - 1;

  /// True when the current turn is the very last one of the game.
  bool get isLastTurn => isLastTeam && roundNumber >= settings.roundCount;

  /// Categories the current team can pick from.
  List<PantomimeCategory> get categories => _book.categories;

  /// True once a category and a level are chosen.
  bool get hasTurnSelection => currentCategory != null && currentLevel != null;

  /// Chooses the cards for the current turn; [level] may still be undecided.
  /// Ignored once the turn is running.
  void selectTurn({required PantomimeCategory category, int? level}) {
    if (phase != PantomimePhase.ready) return;
    if (level != null && !kPantomimeLevels.contains(level)) {
      throw ArgumentError.value(level, 'level', 'Not a difficulty level');
    }
    currentCategory = category;
    currentLevel = level;
    _deck = const [];
    notifyListeners();
  }

  /// Teams with the highest score; more than one on a draw.
  List<PantomimeTeam> get winners {
    final best = teams.map((t) => t.score).reduce((a, b) => a > b ? a : b);
    return teams.where((t) => t.score == best).toList();
  }

  /// Starts the current team's turn and the countdown.
  void beginRound() {
    if (phase != PantomimePhase.ready) return;
    if (!hasTurnSelection) return;
    phase = PantomimePhase.playing;
    remainingSeconds = roundSeconds;
    _drawWord();
    // Nothing to play with unless a first card could be drawn.
    if (currentWord == null) {
      remainingSeconds = 0;
      phase = PantomimePhase.ready;
      notifyListeners();
      return;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    notifyListeners();
  }

  /// Awards the word's points plus the speed bonus and ends the turn at once.
  void markCorrect() {
    if (phase != PantomimePhase.playing || currentWord == null) return;
    roundSpeedBonus = speedBonus(
      currentWord!.level,
      remainingSeconds,
      roundSeconds,
    );
    roundScore += currentWord!.level + roundSpeedBonus;
    _closeRound();
  }

  /// Ends the turn with 0 points.
  void skipWord() {
    if (phase != PantomimePhase.playing) return;
    roundScore = 0;
    roundSpeedBonus = 0;
    _closeRound();
  }

  /// Ends the turn early and banks the round score.
  void endRound() {
    if (phase != PantomimePhase.playing) return;
    _closeRound();
  }

  /// Advances to the next turn, or to the winner screen after the last one.
  void nextRound() {
    if (phase != PantomimePhase.roundEnded) return;
    currentTeamIndex++;
    roundScore = 0;
    roundSpeedBonus = 0;
    currentWord = null;
    // Every team picks again for its own turn.
    _deck = const [];
    currentCategory = null;
    currentLevel = null;
    if (currentTeamIndex >= teams.length) {
      currentTeamIndex = 0;
      if (roundNumber >= settings.roundCount) {
        phase = PantomimePhase.finished;
      } else {
        roundNumber++;
        phase = PantomimePhase.ready;
      }
    } else {
      phase = PantomimePhase.ready;
    }
    notifyListeners();
  }

  /// Resets scores so the same teams can play again.
  void restart() {
    _timer?.cancel();
    _deck = const [];
    _usedWords.clear();
    currentCategory = null;
    currentLevel = null;
    for (final team in teams) {
      team
        ..score = 0
        ..lastRoundScore = 0;
    }
    currentTeamIndex = 0;
    roundNumber = 1;
    remainingSeconds = 0;
    roundScore = 0;
    roundSpeedBonus = 0;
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

  /// Draws the next card, or leaves [currentWord] null when there is none.
  void _drawWord() {
    if (_deck.isEmpty) {
      var deck = _drawDeck();
      if (deck.isEmpty) {
        // Every card of this category and level has been played; start over.
        final seen = _book.query(
          categoryId: currentCategory?.id,
          levels: {?currentLevel},
        );
        _usedWords.removeAll(seen.map((w) => w.text));
        deck = _drawDeck();
      }
      if (deck.isEmpty) {
        currentWord = null;
        return;
      }
      // Keep the current card from coming straight back.
      if (deck.length > 1 && deck.last.text == currentWord?.text) {
        deck.insert(0, deck.removeLast());
      }
      _deck = deck;
    }
    currentWord = _deck.removeLast();
    _usedWords.add(currentWord!.text);
  }

  List<PantomimeWord> _drawDeck() => _book
      .shuffled(
        notFirst: currentWord,
        categoryId: currentCategory?.id,
        levels: {?currentLevel},
      )
      .where((w) => !_usedWords.contains(w.text))
      .toList();

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
