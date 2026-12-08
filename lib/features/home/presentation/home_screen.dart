import 'package:flutter/material.dart';

import '../../cheshmak/presentation/cheshmak_screen.dart';
import '../../pantomime/presentation/pantomime_screen.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/game_card.dart';

/// Landing screen: one card per game, in Persian.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  /// Placeholder games; replaced by real feature data later.
  static const List<GameCardData> _games = [
    GameCardData(
      title: 'پانتومیم',
      subtitle: 'با حرکات بدن فیلم را بازی کن',
      icon: Icons.theater_comedy_rounded,
      colorIndex: 0,
    ),
    GameCardData(
      title: 'چشمک',
      subtitle: 'نگاهت را لو نده',
      icon: Icons.visibility_rounded,
      colorIndex: 1,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text(AppTheme.appTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text('یک بازی انتخاب کن', style: textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(
              'برای شروع، یکی از بازی‌ها را لمس کن',
              style: textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            GameCard(
              data: _games[0],
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const PantomimeScreen()),
              ),
            ),
            const SizedBox(height: 16),
            GameCard(
              data: _games[1],
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const CheshmakScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
