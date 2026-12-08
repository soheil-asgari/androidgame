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
    test('ships 3 categories with 50 words each over 3 levels', () {
      final raw = File(PantomimeWordBook.assetPath).readAsStringSync();
      final book = PantomimeWordBook.fromJson(jsonDecode(raw) as List<dynamic>);

      expect(book.categories.map((c) => c.id), ['movies', 'objects', 'jobs']);
      expect(book.words.length, 150);
      for (final category in book.categories) {
        expect(book.query(categoryId: category.id).length, 50);
        expect(category.levels.map((l) => l.level), kPantomimeLevels);
        for (final level in kPantomimeLevels) {
          expect(
            book.query(categoryId: category.id, levels: {level}).length,
            greaterThan(0),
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
        roundSeconds: 30,
      ),
      book(),
    );

    test('each team plays once per round, then the winner is announced', () {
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
      expect(game.remainingSeconds, 30);
      expect(game.currentWord, isNotNull);

      final first = game.currentWord;
      game.markCorrect();
      expect(game.roundScore, 6);
      expect(game.currentWord, isNot(first));
      expect(game.currentWord?.level, 6);

      game.skipWord();
      expect(game.roundScore, 6);

      // Ends with the full 30 seconds left, so the speed bonus is 3.
      game.endRound();
      expect(game.phase, PantomimePhase.roundEnded);
      expect(game.teams[0].score, 9);
      expect(game.roundSpeedBonus, 3);

      game.nextRound();
      expect(game.phase, PantomimePhase.ready);
      expect(game.currentTeam.name, 'تیم 2');
      expect(game.currentCategory, isNull);
      expect(game.currentLevel, isNull);

      game.selectTurn(category: game.categories.single, level: 9);
      game.beginRound();
      game.markCorrect();
      game.endRound();
      // 9 points plus the full speed bonus of 3.
      expect(game.teams[1].score, 12);
      game.nextRound();
      expect(game.phase, PantomimePhase.finished);
      expect(game.winners.single.name, 'تیم 2');
    });

    test('every team plays once per round over several rounds', () {
      final game = PantomimeGame(
        PantomimeSettings(
          teamNames: const ['الف', 'ب'],
          roundSeconds: 30,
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
          game.endRound();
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
          roundSeconds: 30,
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
        PantomimeSettings(teamNames: const ['یک', 'دو'], roundSeconds: 30),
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
        PantomimeSettings(teamNames: const ['یک', 'دو'], roundSeconds: 30),
        PantomimeWordBook.fromJson([
          categoryJson('a', 'الف', perLevel: const {3: 2, 6: 2}),
          categoryJson('b', 'ب', perLevel: const {3: 2, 6: 2}),
        ]),
      );
      addTearDown(game.dispose);
      game.selectTurn(category: game.categories[1], level: 6);
      game.beginRound();

      final seen = <String>{};
      for (var i = 0; i < 2; i++) {
        final word = game.currentWord!;
        expect(word.categoryId, 'b');
        expect(word.level, 6);
        expect(seen.add(word.text), isTrue);
        game.markCorrect();
      }
      // Pool is exhausted after two cards; a third draw would repeat.
      expect(seen.length, 2);
    });

    test('draws again once every card of the choice has been used', () {
      final game = PantomimeGame(
        PantomimeSettings(teamNames: const ['یک', 'دو'], roundSeconds: 30),
        PantomimeWordBook.fromJson([
          categoryJson('a', 'الف', perLevel: const {3: 2}),
        ]),
      );
      addTearDown(game.dispose);
      game.selectTurn(category: game.categories.single, level: 3);
      game.beginRound();

      final first = game.currentWord!.text;
      game.markCorrect();
      final second = game.currentWord!.text;
      expect(second, isNot(first));
      game.markCorrect();
      // Pool exhausted, so the choice is reshuffled and play continues.
      expect(game.currentWord, isNotNull);
      expect({first, second}, contains(game.currentWord!.text));
      expect(game.roundScore, 6);
      game.markCorrect();
      expect(game.roundScore, 9);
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
      game.beginRound();

      await tester.pump(const Duration(seconds: 29));
      expect(game.phase, PantomimePhase.playing);
      expect(game.remainingSeconds, 1);

      await tester.pump(const Duration(seconds: 1));
      expect(game.phase, PantomimePhase.roundEnded);
      expect(game.remainingSeconds, 0);
    });

    test('ending early adds a speed bonus to the round score', () {
      final game = newGame();
      addTearDown(game.dispose);
      game.selectTurn(category: game.categories.single, level: 3);
      game.beginRound();

      // No ticks, so all 30 seconds are still left.
      game.markCorrect();
      game.endRound();

      expect(game.roundSpeedBonus, 3);
      expect(game.teams[0].lastRoundScore, 6);
      expect(game.teams[0].score, 6);

      game.nextRound();
      expect(game.roundSpeedBonus, 0);
      expect(game.teams[0].score, 6);
    });

    test('restart clears scores and keeps the teams', () {
      final game = newGame();
      addTearDown(game.dispose);
      game.selectTurn(category: game.categories.single, level: 3);
      game.beginRound();
      game.markCorrect();
      game.endRound();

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

  group('pantomimeSpeedBonus', () {
    test('is 0 when no time is left', () {
      expect(pantomimeSpeedBonus(remainingSeconds: 0, roundSeconds: 60), 0);
      expect(pantomimeSpeedBonus(remainingSeconds: 0, roundSeconds: 30), 0);
    });

    test('is 3 only when almost the whole round was left', () {
      expect(pantomimeSpeedBonus(remainingSeconds: 60, roundSeconds: 60), 3);
      expect(pantomimeSpeedBonus(remainingSeconds: 59, roundSeconds: 60), 2);
    });

    test('grows proportionally with remaining time', () {
      expect(pantomimeSpeedBonus(remainingSeconds: 30, roundSeconds: 60), 1);
      expect(pantomimeSpeedBonus(remainingSeconds: 45, roundSeconds: 60), 2);
      expect(pantomimeSpeedBonus(remainingSeconds: 1, roundSeconds: 30), 0);
    });

    test('is never negative or above 3', () {
      expect(pantomimeSpeedBonus(remainingSeconds: -5, roundSeconds: 60), 0);
      expect(pantomimeSpeedBonus(remainingSeconds: 300, roundSeconds: 60), 3);
      expect(pantomimeSpeedBonus(remainingSeconds: 10, roundSeconds: 0), 0);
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
