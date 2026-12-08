import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:party_games/main.dart';

void main() {
  testWidgets('Home shows a card for each game in RTL', (WidgetTester tester) async {
    await tester.pumpWidget(const PartyGamesApp());

    expect(
      Directionality.of(tester.element(find.text('یک بازی انتخاب کن'))),
      TextDirection.rtl,
    );

    expect(find.text('پانتومیم'), findsOneWidget);
    expect(find.text('چشمک'), findsOneWidget);

    await tester.tap(find.text('پانتومیم'));
    await tester.pumpAndSettle();
    expect(find.text('به‌زودی'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('چشمک'));
    await tester.pumpAndSettle();
    expect(find.text('به‌زودی'), findsOneWidget);

    expect(find.text('پانتومیم'), findsNothing);
  });
}
