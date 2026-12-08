import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/utils/persian_digits.dart';
import '../../logic/pantomime_game.dart';
import 'standings_list.dart';

/// Score board shown after a team's turn ends.
class PantomimeRoundResultView extends StatelessWidget {
  const PantomimeRoundResultView({
    super.key,
    required this.game,
    required this.onNext,
  });

  final PantomimeGame game;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final team = game.currentTeam;
    final bonus = game.roundSpeedBonus;
    final score = PersianDigits.format(team.lastRoundScore);
    final base = PersianDigits.format(team.lastRoundScore - bonus);
    final bonusText = PersianDigits.format(bonus);
    // e.g. "۶ + ۲" when a speed bonus was earned.
    final scoreLabel = bonus > 0 ? '$base + $bonusText' : score;

    return _ResultScaffold(
      icon: Icons.timer_off_rounded,
      color: AppColors.tertiary,
      title: 'وقت تمام شد!',
      subtitle: '${team.name} در این نوبت $scoreLabel امتیاز گرفت',
      game: game,
      highlight: team,
      primaryLabel: game.isLastTeam ? 'مشاهده نتایج' : 'تیم بعدی',
      onPrimary: onNext,
    );
  }
}

/// Final screen naming the winner (or the tied teams).
class PantomimeWinnerView extends StatelessWidget {
  const PantomimeWinnerView({
    super.key,
    required this.game,
    required this.onPlayAgain,
    required this.onNewGame,
  });

  final PantomimeGame game;
  final VoidCallback onPlayAgain;
  final VoidCallback onNewGame;

  @override
  Widget build(BuildContext context) {
    final winners = game.winners;
    final isDraw = winners.length > 1;

    return _ResultScaffold(
      icon: Icons.emoji_events_rounded,
      color: AppColors.tertiary,
      title: isDraw ? 'مساوی شد!' : 'برنده بازی',
      subtitle: winners.map((t) => t.name).join(' و '),
      game: game,
      standalone: true,
      primaryLabel: 'بازی دوباره',
      onPrimary: onPlayAgain,
      secondaryLabel: 'بازی جدید',
      onSecondary: onNewGame,
    );
  }
}

class _ResultScaffold extends StatelessWidget {
  const _ResultScaffold({
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.game,
    required this.primaryLabel,
    required this.onPrimary,
    this.highlight,
    this.standalone = false,
    this.secondaryLabel,
    this.onSecondary,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final PantomimeGame game;
  final PantomimeTeam? highlight;

  /// Whether this view provides its own scaffold (no hosting app bar).
  final bool standalone;
  final String primaryLabel;
  final VoidCallback onPrimary;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    final content = Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      child: Column(
        children: [
          const Spacer(),
          Icon(icon, size: 72, color: color),
          const SizedBox(height: 16),
          Text(title, style: textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: textTheme.bodyLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 32),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text('جدول امتیازات', style: textTheme.titleMedium),
          ),
          const SizedBox(height: 12),
          StandingsList(game: game, highlight: highlight),
          const Spacer(),
          FilledButton(
            onPressed: onPrimary,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Text(primaryLabel, style: const TextStyle(fontSize: 18)),
            ),
          ),
          if (secondaryLabel != null) ...[
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: onSecondary,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  secondaryLabel!,
                  style: const TextStyle(fontSize: 18),
                ),
              ),
            ),
          ],
        ],
      ),
    );

    if (!standalone) {
      return content;
    }
    return Scaffold(body: SafeArea(child: content));
  }
}
