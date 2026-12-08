import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/pantomime_word_book.dart';

/// Round lengths offered on the setup screen, in seconds.
const List<int> kPantomimeRoundOptions = [30, 60, 90];

/// Extra points (0 to 3) awarded for guessing fast, proportional to the
/// time left when the round ends. Tune the cap or the ratio here.
int pantomimeSpeedBonus({
  required int remainingSeconds,
  required int roundSeconds,
}) {
  if (roundSeconds <= 0 || remainingSeconds <= 0) return 0;
  return (3 * remainingSeconds / roundSeconds).floor().clamp(0, 3);
}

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

/// Settings chosen in the setup dialog.
@immutable
class PantomimeSettings {
  const PantomimeSettings({
    required this.teamNames,
    required this.roundSeconds,
    this.roundCount = 1,
  });

  final List<String> teamNames;
  final int roundSeconds;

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

/// State machine for one full game: each team takes a single timed turn.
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
  int roundScore = 0;

  /// Speed bonus of the most recent turn (0 to 3).
  int roundSpeedBonus = 0;
  PantomimeWord? currentWord;

  /// Category chosen for the current turn.
  PantomimeCategory? currentCategory;

  /// Difficulty chosen for the current turn.
  int? currentLevel;

  List<PantomimeWord> _deck = const [];
  Timer? _timer;

  PantomimeTeam get currentTeam => teams[currentTeamIndex];

  int get roundSeconds => settings.roundSeconds;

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

  /// Awards the level's points and moves to the next card.
  void markCorrect() {
    if (phase != PantomimePhase.playing || currentWord == null) return;
    roundScore += currentWord!.level;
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
    roundSpeedBonus = pantomimeSpeedBonus(
      remainingSeconds: remainingSeconds,
      roundSeconds: roundSeconds,
    );
    remainingSeconds = 0;
    final total = roundScore + roundSpeedBonus;
    currentTeam
      ..score += total
      ..lastRoundScore = total;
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
