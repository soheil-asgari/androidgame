import 'package:flutter_test/flutter_test.dart';
import 'package:party_games/features/pantomime/data/pantomime_word_book.dart';
import 'package:party_games/features/pantomime/logic/pantomime_game.dart';
import 'package:party_games/shared/utils/persian_digits.dart';

void main() {
  group('PantomimeWordBook', () {
    test('ships 3 categories with 50 words each', () {
      final book = PantomimeWordBook.fromJson({
        for (final label in ['فیلم', 'اشیا', 'شغل‌ها'])
          label: {'label': label, 'words': List.generate(50, (i) => '$label $i')},
      });

      expect(book.categories.length, 3);
      expect(book.words.length, 150);
    });

    test('shuffled never repeats the previous card first', () {
      final book = PantomimeWordBook.fromJson({
        'a': {'label': 'الف', 'words': ['یک', 'دو']},
      });
      final last = book.words.first;

      final deck = book.shuffled(last);
      expect(deck.length, 2);
      expect(deck.first.text, isNot(last.text));
    });
  });

  group('PantomimeGame', () {
    PantomimeWordBook book() => PantomimeWordBook.fromJson({
      'a': {'label': 'الف', 'words': ['یک', 'دو', 'سه']},
    });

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
