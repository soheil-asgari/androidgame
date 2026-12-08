import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:party_games/core/theme/app_theme.dart';
import 'package:party_games/features/pantomime/data/pantomime_word_book.dart';
import 'package:party_games/features/pantomime/presentation/pantomime_screen.dart';
import 'package:party_games/main.dart';
import 'package:party_games/shared/utils/persian_digits.dart';

/// Fake word list, so the widget test needs no asset IO.
PantomimeWordBook testBook() {
  return PantomimeWordBook.fromJson([
    for (final entry in {
      'movies': 'فیلم و سریال',
      'objects': 'اشیا',
      'jobs': 'شغل‌ها',
    }.entries)
      {
        'id': entry.key,
        'name': entry.value,
        'levels': [
          for (final level in kPantomimeLevels)
            {
              'level': level,
              'words': [for (var i = 0; i < 17; i++) '${entry.value} $i'],
            },
        ],
      },
  ]);
}

/// Pumps one frame plus the animations triggered by a phase change.
Future<void> settlePhase(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  testWidgets('Home shows a card for each game in RTL', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const PartyGamesApp());

    expect(
      Directionality.of(tester.element(find.text('یک بازی انتخاب کن'))),
      TextDirection.rtl,
    );

    expect(find.text('پانتومیم'), findsOneWidget);
    expect(find.text('چشمک'), findsOneWidget);

    await tester.tap(find.text('چشمک'));
    await tester.pumpAndSettle();
    expect(find.text('به‌زودی'), findsOneWidget);
  });

  testWidgets('Pantomime plays a full game', (WidgetTester tester) async {
    // Phone-sized viewport so the layout matches a real device.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        builder: (context, child) => Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        ),
        home: PantomimeScreen(loadBook: () async => testBook()),
      ),
    );
    await settlePhase(tester);

    // Setup dialog opens automatically over the empty screen.
    expect(find.text('تعداد تیم‌ها'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('تعداد تیم‌ها'))),
      TextDirection.rtl,
    );

    // Steppers: teams 2 -> 4, rounds stays at 1. pump only: the loading
    // spinner behind the dialog never settles.
    await tester.tap(find.byIcon(Icons.add_circle_outline_rounded).first);
    await tester.pump();
    await tester.tap(find.byIcon(Icons.add_circle_outline_rounded).first);
    await tester.pump();
    expect(find.text('۴'), findsOneWidget);

    await tester.tap(find.text('۳۰ ثانیه'));
    await tester.pump();
    await tester.tap(find.text('شروع بازی'));
    await settlePhase(tester);

    for (var turn = 1; turn <= 4; turn++) {
      // Ready: pick a category and a level, then hand the device over
      final level = switch (turn) {
        1 => 3,
        2 => 6,
        _ => 9,
      };
      final points = PersianDigits.format(level);
      final levelLabel = switch (level) {
        3 => 'آسان',
        6 => 'متوسط',
        _ => 'سخت',
      };

      Future<void> tapVisible(Finder finder) async {
        await tester.ensureVisible(finder);
        await tester.pumpAndSettle();
        await tester.tap(finder);
        await settlePhase(tester);
      }

      // Intro: hand the device over to the next team.
      await tapVisible(find.text('ادامه'));

      // Category picker: nothing chosen yet, so the turn cannot start.
      expect(find.text('دسته‌بندی را انتخاب کنید'), findsOneWidget);
      await tapVisible(find.text('فیلم و سریال'));

      // Level picker: pick a level, then start the turn.
      expect(find.text('درجه سختی را انتخاب کنید'), findsOneWidget);
      await tapVisible(find.text(levelLabel));
      await tapVisible(find.text('شروع نوبت'));

      // Playing: a card from the chosen category and level, countdown runs
      final words = testBook()
          .query(categoryId: 'movies', levels: {level})
          .map((w) => w.text);
      expect(
        words.any((w) => find.text(w).evaluate().isNotEmpty),
        isTrue,
        reason: 'a card from the chosen category and level should be on screen',
      );
      expect(find.text('فیلم و سریال'), findsOneWidget);
      expect(find.text('$points امتیاز'), findsOneWidget);
      expect(find.text('۰:۳۰'), findsOneWidget);
      await tester.tap(find.text('درست'));
      await tester.pump();
      expect(
        find.text('تیم ${PersianDigits.format(turn)} · $points امتیاز'),
        findsOneWidget,
      );
      await tester.tap(find.text('رد شدن'));
      await tester.pump();
      expect(
        find.text('تیم ${PersianDigits.format(turn)} · $points امتیاز'),
        findsOneWidget,
      );

      // Timer runs out
      await tester.pump(const Duration(seconds: 30));
      await settlePhase(tester);

      expect(find.text('وقت تمام شد!'), findsOneWidget);
      expect(
        find.text(
          'تیم ${PersianDigits.format(turn)} در این نوبت $points امتیاز گرفت',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text(turn < 4 ? 'تیم بعدی' : 'مشاهده نتایج'));
      await settlePhase(tester);
    }

    // Winner: the teams scored 3, 6, 9 and 9, so the two hard turns tie
    expect(find.text('مساوی شد!'), findsOneWidget);
    expect(find.text('تیم ۳ و تیم ۴'), findsOneWidget);

    await tester.tap(find.text('بازی دوباره'));
    await settlePhase(tester);
    expect(find.text('ادامه'), findsOneWidget);
    await tester.tap(find.text('ادامه'));
    await settlePhase(tester);
    expect(find.text('دسته‌بندی را انتخاب کنید'), findsOneWidget);
    await tester.tap(find.text('اشیا'));
    await settlePhase(tester);
    expect(find.text('درجه سختی را انتخاب کنید'), findsOneWidget);
    await tester.tap(find.text('متوسط'));
    await settlePhase(tester);
    await tester.tap(find.text('شروع نوبت'));
    await settlePhase(tester);
    expect(find.text('۰:۳۰'), findsOneWidget);
  });
}
