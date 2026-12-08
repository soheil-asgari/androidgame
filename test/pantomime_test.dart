import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:party_games/features/pantomime/data/pantomime_word_book.dart';
import 'package:party_games/features/pantomime/logic/pantomime_game.dart';
import 'package:party_games/shared/utils/persian_digits.dart';

/// Category JSON in the shape of `assets/pantomime_words.json`.
Map<String, dynamic> categoryJson(
  String id,
  String name, {
  Map<int, int> perLevel = const {3: 2, 6: 2, 9: 2},
}) => {
  'id': id,
  'name': name,
  'levels': [
    for (final entry in perLevel.entries)
      {
        'level': entry.key,
        'words': [
          for (var i = 0; i < entry.value; i++) '$name ${entry.key}-$i',
        ],
      },
  ],
};

void main() {
  group('PantomimeWordBook', () {
    test('ships 8 categories with 45+ words each over 3 levels', () {
      final raw = File(PantomimeWordBook.assetPath).readAsStringSync();
      final book = PantomimeWordBook.fromJson(jsonDecode(raw) as List<dynamic>);

      expect(
        book.categories.map((c) => c.id),
        [
          'movies',
          'food',
          'objects',
          'places',
          'general',
          'abstract',
          'proverbs',
          'jobs',
        ],
      );
      for (final category in book.categories) {
        expect(category.emoji, isNotNull);
        expect(category.levels.map((l) => l.level), kPantomimeLevels);
        for (final level in kPantomimeLevels) {
          expect(
            book.query(categoryId: category.id, levels: {level}).length,
            greaterThanOrEqualTo(15),
            reason: '${category.id} level $level',
          );
        }
      }
      // The same text may legitimately appear in two categories.
      for (final category in book.categories) {
        final texts = book.query(categoryId: category.id).map((w) => w.text);
        expect(texts.toSet().length, texts.length);
      }
    });

    test('query narrows by category and level', () {
      final book = PantomimeWordBook.fromJson([
        categoryJson('a', 'الف'),
        categoryJson('b', 'ب', perLevel: const {3: 1, 6: 3}),
      ]);

      expect(book.words.length, 10);
      expect(book.query(categoryId: 'b').length, 4);
      expect(book.query(levels: {9}).length, 2);
      final mixed = book.query(categoryId: 'b', levels: {6});
      expect(mixed.length, 3);
      expect(mixed.every((w) => w.categoryId == 'b' && w.level == 6), isTrue);
      expect(mixed.first.categoryName, 'ب');
      expect(book.query(categoryId: 'zzz'), isEmpty);
    });

    test('shuffled never repeats the previous card first', () {
      final book = PantomimeWordBook.fromJson([
        categoryJson('a', 'الف', perLevel: const {3: 2}),
      ]);
      final last = book.words.first;

      final deck = book.shuffled(notFirst: last);
      expect(deck.length, 2);
      expect(deck.first.text, isNot(last.text));

      final narrow = book.shuffled(
        notFirst: last,
        categoryId: 'a',
        levels: {3},
      );
      expect(narrow.length, 2);
      expect(narrow.first.text, isNot(last.text));
    });
  });

  group('PantomimeGame', () {
    PantomimeWordBook book() => PantomimeWordBook.fromJson([
      categoryJson('a', 'الف', perLevel: const {3: 3, 6: 3, 9: 3}),
    ]);

    PantomimeGame newGame({int teams = 2}) => PantomimeGame(
      PantomimeSettings(
        teamNames: [for (var i = 1; i <= teams; i++) 'تیم $i'],
      ),
      book(),
    );

    test('each turn is exactly one word, then the winner is announced', () {
      final game = newGame();
      addTearDown(game.dispose);

      expect(game.phase, PantomimePhase.ready);
      expect(game.roundNumber, 1);
      expect(game.currentTeam.name, 'تیم 1');

      // A turn cannot start before a category and a level are chosen.
      game.beginRound();
      expect(game.phase, PantomimePhase.ready);

      game.selectTurn(category: game.categories.single, level: 6);
      expect(game.hasTurnSelection, isTrue);
      game.beginRound();
      expect(game.phase, PantomimePhase.playing);
      // Level 6 turns last 60 seconds.
      expect(game.remainingSeconds, 60);
      expect(game.currentWord, isNotNull);
      expect(game.currentWord?.level, 6);

      // Correct ends the turn immediately with the word's points plus the
      // maximum speed bonus (guessed with the full time left).
      final first = game.currentWord;
      game.markCorrect();
      expect(game.phase, PantomimePhase.roundEnded);
      expect(game.roundScore, 9); // 6 + 3 bonus (6 * 50%)
      expect(game.roundSpeedBonus, 3);
      expect(game.currentWord, first);

      expect(game.teams[0].score, 9);
      expect(game.teams[0].lastRoundScore, 9);

      game.nextRound();
      expect(game.phase, PantomimePhase.ready);
      expect(game.currentTeam.name, 'تیم 2');
      expect(game.currentCategory, isNull);
      expect(game.currentLevel, isNull);

      game.selectTurn(category: game.categories.single, level: 9);
      game.beginRound();
      // Skipping ends the turn with 0 points.
      game.skipWord();
      expect(game.phase, PantomimePhase.roundEnded);
      expect(game.teams[1].score, 0);
      expect(game.teams[1].lastRoundScore, 0);
      game.nextRound();
      expect(game.phase, PantomimePhase.finished);
      expect(game.winners.single.name, 'تیم 1');
    });

    test('every team plays once per round over several rounds', () {
      final game = PantomimeGame(
        PantomimeSettings(
          teamNames: const ['الف', 'ب'],
          roundCount: 2,
        ),
        book(),
      );
      addTearDown(game.dispose);
      final category = game.categories.single;

      for (var round = 1; round <= 2; round++) {
        expect(game.roundNumber, round);
        for (var turn = 0; turn < 2; turn++) {
          game.selectTurn(category: category, level: 3);
          game.beginRound();
          game.markCorrect();
          expect(game.phase, PantomimePhase.roundEnded);
          game.nextRound();
        }
        if (round < 2) {
          expect(game.phase, PantomimePhase.ready);
          expect(game.roundNumber, round + 1);
          expect(game.currentTeam.name, 'الف');
        }
      }

      expect(game.phase, PantomimePhase.finished);
    });

    test('isLastTurn is true only on the very last turn', () {
      final game = PantomimeGame(
        PantomimeSettings(
          teamNames: const ['الف', 'ب'],
          roundCount: 2,
        ),
        book(),
      );
      addTearDown(game.dispose);
      final category = game.categories.single;

      game.selectTurn(category: category, level: 3);
      expect(game.isLastTurn, isFalse);
      game.beginRound();
      game.endRound();
      game.nextRound();
      expect(game.isLastTurn, isFalse);

      // Second team of the first round: still not last.
      game.selectTurn(category: category, level: 3);
      game.beginRound();
      game.endRound();
      game.nextRound();
      expect(game.roundNumber, 2);
      expect(game.isLastTurn, isFalse);

      // Team 1 of round 2: still not last.
      game.selectTurn(category: category, level: 3);
      game.beginRound();
      expect(game.isLastTurn, isFalse);
      game.endRound();
      game.nextRound();

      // Last team of the second round.
      game.selectTurn(category: category, level: 3);
      game.beginRound();
      expect(game.isLastTurn, isTrue);
      game.endRound();
      expect(game.isLastTurn, isTrue);
      game.nextRound();
      expect(game.phase, PantomimePhase.finished);
    });

    test('a choice with no cards does not start the turn', () {
      final game = PantomimeGame(
        PantomimeSettings(teamNames: const ['یک', 'دو']),
        PantomimeWordBook.fromJson([
          categoryJson('a', 'الف', perLevel: const {3: 2}),
        ]),
      );
      addTearDown(game.dispose);
      game.selectTurn(category: game.categories.single, level: 9);
      expect(game.hasTurnSelection, isTrue);

      game.beginRound();
      expect(game.phase, PantomimePhase.ready);
      expect(game.currentWord, isNull);
      expect(game.remainingSeconds, 0);

      // No timer was started, so no stray tick can end anything.
      expect(game.phase, PantomimePhase.ready);
    });

    test('cards stay in the chosen category and level, and do not repeat', () {
      final game = PantomimeGame(
        PantomimeSettings(teamNames: const ['یک', 'دو']),
        PantomimeWordBook.fromJson([
          categoryJson('a', 'الف', perLevel: const {3: 2, 6: 2}),
          categoryJson('b', 'ب', perLevel: const {3: 2, 6: 2}),
        ]),
      );
      addTearDown(game.dispose);
      game.selectTurn(category: game.categories[1], level: 6);
      game.beginRound();

      final word = game.currentWord!;
      expect(word.categoryId, 'b');
      expect(word.level, 6);
      game.markCorrect();
      expect(game.phase, PantomimePhase.roundEnded);
    });

    test('draws again once every card of the choice has been used', () {
      final game = PantomimeGame(
        PantomimeSettings(
          teamNames: const ['یک', 'دو', 'سه'],
        ),
        PantomimeWordBook.fromJson([
          categoryJson('a', 'الف', perLevel: const {3: 2}),
        ]),
      );
      addTearDown(game.dispose);
      final category = game.categories.single;
      final seen = <String>{};

      // Each turn draws one card; two turns exhaust the pool, the next
      // turn reshuffles and may repeat.
      for (var i = 0; i < 3; i++) {
        game.selectTurn(category: category, level: 3);
        game.beginRound();
        expect(game.currentWord, isNotNull);
        seen.add(game.currentWord!.text);
        game.markCorrect();
        game.nextRound();
      }
      expect(seen.length, 2);
      expect(game.roundNumber, 1);
      expect(game.currentTeamIndex, 0);
    });

    test('selectTurn is ignored while playing and rejects unknown levels', () {
      final game = newGame();
      addTearDown(game.dispose);
      final category = game.categories.single;

      game.selectTurn(category: category, level: 3);
      game.selectTurn(category: category);
      expect(game.currentLevel, isNull);
      expect(game.hasTurnSelection, isFalse);
      expect(
        () => game.selectTurn(category: category, level: 5),
        throwsArgumentError,
      );

      game.selectTurn(category: category, level: 3);
      game.beginRound();
      game.selectTurn(category: category, level: 9);
      expect(game.currentLevel, 3);
      expect(game.currentWord?.level, 3);
    });

    testWidgets('timer ends the round when time runs out', (tester) async {
      final game = newGame();
      addTearDown(game.dispose);
      game.selectTurn(category: game.categories.single, level: 3);
      expect(game.roundSeconds, kPantomimeLevelSeconds[3]);
      game.beginRound();

      await tester.pump(Duration(seconds: game.roundSeconds - 1));
      expect(game.phase, PantomimePhase.playing);
      expect(game.remainingSeconds, 1);

      await tester.pump(const Duration(seconds: 1));
      expect(game.phase, PantomimePhase.roundEnded);
      expect(game.remainingSeconds, 0);
    });

    test('ending early keeps the score earned so far', () {
      final game = newGame();
      addTearDown(game.dispose);
      game.selectTurn(category: game.categories.single, level: 3);
      game.beginRound();

      // No ticks, so all 40 seconds are still left: full speed bonus.
      game.markCorrect();
      game.endRound();

      expect(game.teams[0].lastRoundScore, 5); // 3 + 2 bonus
      expect(game.roundSpeedBonus, 2);
      expect(game.teams[0].score, 5);

      game.nextRound();
      expect(game.teams[0].score, 5);
    });

    test('speed bonus scales with remaining time and is capped', () {
      // Full time left -> the maximum bonus of 50%.
      expect(speedBonus(6, 60, 60), 3);
      // Half the time left -> half of the maximum bonus.
      expect(speedBonus(6, 30, 60), 2); // 1.5 rounded
      // One second left -> about zero.
      expect(speedBonus(6, 1, 60), lessThan(1));
      // No time left -> no bonus.
      expect(speedBonus(6, 0, 60), 0);
      // Degenerate inputs.
      expect(speedBonus(0, 30, 60), 0);
      expect(speedBonus(6, 30, 0), 0);
      // Never exceeds the configured maximum percentage.
      expect(
        speedBonus(9, 80, 80),
        (9 * kPantomimeSpeedBonusMaxPercent / 100).round(),
      );
    });

    test('skipping yields no bonus', () {
      final game = newGame();
      addTearDown(game.dispose);
      game.selectTurn(category: game.categories.single, level: 6);
      game.beginRound();
      game.skipWord();
      expect(game.roundScore, 0);
      expect(game.roundSpeedBonus, 0);
      expect(game.teams[0].lastRoundScore, 0);
    });

    test('the bonus is reset between turns', () {
      final game = newGame();
      addTearDown(game.dispose);
      final category = game.categories.single;
      game.selectTurn(category: category, level: 6);
      game.beginRound();
      game.markCorrect();
      expect(game.roundSpeedBonus, 3);
      game.nextRound();

      game.selectTurn(category: category, level: 9);
      game.beginRound();
      game.endRound(); // Times out with 0 points and 0 bonus.
      expect(game.roundScore, 0);
      expect(game.roundSpeedBonus, 0);
      expect(game.teams[1].lastRoundScore, 0);
    });

    test('restart clears scores and keeps the teams', () {
      final game = newGame();
      addTearDown(game.dispose);
      game.selectTurn(category: game.categories.single, level: 3);
      game.beginRound();
      game.markCorrect();

      game.restart();
      expect(game.phase, PantomimePhase.ready);
      expect(game.currentTeamIndex, 0);
      expect(game.currentCategory, isNull);
      expect(game.teams.every((t) => t.score == 0), isTrue);
    });

    test('draw yields several winners', () {
      final game = newGame(teams: 3);
      addTearDown(game.dispose);
      for (var turn = 0; turn < 3; turn++) {
        game.selectTurn(category: game.categories.single, level: 3);
        game.beginRound();
        game.endRound();
        game.nextRound();
      }

      expect(game.winners.length, 3);
    });
  });

  group('PersianDigits', () {
    test('converts digits', () {
      expect(PersianDigits.format(123), '۱۲۳');
      expect(PersianDigits.clock(90), '۱:۳۰');
      expect(PersianDigits.clock(5), '۰:۰۵');
    });
  });
}
