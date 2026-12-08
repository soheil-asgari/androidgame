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
      categoryJson('a', 'الف', perLevel: const {3: 3}),
    ]);

    PantomimeGame newGame({int teams = 2}) => PantomimeGame(
      PantomimeSettings(
        teamNames: [for (var i = 1; i <= teams; i++) 'تیم $i'],
        roundSeconds: 30,
      ),
      book(),
    );

    test('each team plays once, then the winner is announced', () {
      final game = newGame();
      addTearDown(game.dispose);

      expect(game.phase, PantomimePhase.ready);
      expect(game.currentTeam.name, 'تیم 1');

      game.beginRound();
      expect(game.phase, PantomimePhase.playing);
      expect(game.remainingSeconds, 30);
      expect(game.currentWord, isNotNull);

      final first = game.currentWord;
      game.markCorrect();
      expect(game.roundScore, 1);
      expect(game.currentWord, isNot(first));

      game.skipWord();
      expect(game.roundScore, 1);

      game.endRound();
      expect(game.phase, PantomimePhase.roundEnded);
      expect(game.teams[0].score, 1);

      game.nextRound();
      expect(game.phase, PantomimePhase.ready);
      expect(game.currentTeam.name, 'تیم 2');

      game.beginRound();
      game.endRound();
      game.nextRound();
      expect(game.phase, PantomimePhase.finished);
      expect(game.winners.single.name, 'تیم 1');
    });

    testWidgets('timer ends the round when time runs out', (tester) async {
      final game = newGame();
      addTearDown(game.dispose);
      game.beginRound();

      await tester.pump(const Duration(seconds: 29));
      expect(game.phase, PantomimePhase.playing);
      expect(game.remainingSeconds, 1);

      await tester.pump(const Duration(seconds: 1));
      expect(game.phase, PantomimePhase.roundEnded);
      expect(game.remainingSeconds, 0);
    });

    test('restart clears scores and keeps the teams', () {
      final game = newGame();
      addTearDown(game.dispose);
      game.beginRound();
      game.markCorrect();
      game.endRound();

      game.restart();
      expect(game.phase, PantomimePhase.ready);
      expect(game.currentTeamIndex, 0);
      expect(game.teams.every((t) => t.score == 0), isTrue);
    });

    test('draw yields several winners', () {
      final game = newGame(teams: 3);
      addTearDown(game.dispose);
      game.beginRound();
      game.endRound();
      game.nextRound();
      game.beginRound();
      game.endRound();
      game.nextRound();
      game.beginRound();
      game.endRound();
      game.nextRound();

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
