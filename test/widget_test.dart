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

    // Setup
    expect(find.text('تنظیمات بازی'), findsOneWidget);
    expect(find.text('۱۵۳ کارت از فیلم و سریال، اشیا، شغل‌ها'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('تنظیمات بازی'))),
      TextDirection.rtl,
    );
    await tester.tap(find.text('۴ تیم'));
    await tester.pumpAndSettle();
    expect(find.text('نام تیم ۴'), findsOneWidget);
    await tester.tap(find.text('۳۰ ثانیه'));
    await tester.pumpAndSettle();
    // The start button sits below the fold on a phone; scroll down to it.
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.tap(find.text('شروع بازی'));
    await settlePhase(tester);

    for (var turn = 1; turn <= 4; turn++) {
      // Ready: hand the device over
      expect(find.text('دستگاه را به این تیم بدهید'), findsOneWidget);
      await tester.tap(find.text('شروع نوبت'));
      await settlePhase(tester);

      // Playing: a card is shown and the countdown runs
      final words = testBook().words.map((w) => w.text);
      expect(
        words.any((w) => find.text(w).evaluate().isNotEmpty),
        isTrue,
        reason: 'a card from the word list should be on screen',
      );
      expect(find.text('۰:۳۰'), findsOneWidget);
      await tester.tap(find.text('درست'));
      await tester.pump();
      expect(
        find.text('تیم ${PersianDigits.format(turn)} · ۱ امتیاز'),
        findsOneWidget,
      );
      await tester.tap(find.text('رد شدن'));
      await tester.pump();
      expect(
        find.text('تیم ${PersianDigits.format(turn)} · ۱ امتیاز'),
        findsOneWidget,
      );

      // Timer runs out
      await tester.pump(const Duration(seconds: 30));
      await settlePhase(tester);

      expect(find.text('وقت تمام شد!'), findsOneWidget);
      expect(
        find.text(
          'تیم ${PersianDigits.format(turn)} در این نوبت ۱ امتیاز گرفت',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text(turn < 4 ? 'تیم بعدی' : 'مشاهده نتایج'));
      await settlePhase(tester);
    }

    // Winner: all four scored the same, so it is a draw
    expect(find.text('مساوی شد!'), findsOneWidget);
    expect(find.text('تیم ۱ و تیم ۲ و تیم ۳ و تیم ۴'), findsOneWidget);

    await tester.tap(find.text('بازی دوباره'));
    await settlePhase(tester);
    expect(find.text('دستگاه را به این تیم بدهید'), findsOneWidget);

    await tester.tap(find.text('شروع نوبت'));
    await settlePhase(tester);
    expect(find.text('۰:۳۰'), findsOneWidget);
  });
}
