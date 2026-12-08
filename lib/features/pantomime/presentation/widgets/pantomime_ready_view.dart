import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/utils/persian_digits.dart';
import '../../logic/pantomime_game.dart';
import 'standings_list.dart';

/// "Hand the device to team X" screen shown before each turn.
class PantomimeReadyView extends StatelessWidget {
  const PantomimeReadyView({super.key, required this.game});

  final PantomimeGame game;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final team = game.currentTeam;
    final color = teamColor(game, team);
    final turn = PersianDigits.format(game.currentTeamIndex + 1);
    final total = PersianDigits.format(game.teams.length);

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('نوبت $turn از $total', style: textTheme.bodyLarge?.copyWith(color: muted)),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 14),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: color),
            ),
            child: Text(
              team.name,
              style: textTheme.headlineMedium?.copyWith(color: color),
            ),
          ),
          const SizedBox(height: 32),
          const Icon(Icons.pan_tool_rounded, size: 56, color: AppColors.onSurfaceMuted),
          const SizedBox(height: 16),
          Text('دستگاه را به این تیم بدهید', style: textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(
            'با فشردن دکمه، کارت اول نمایش داده می‌شود و زمان شروع می‌شود',
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium?.copyWith(color: muted),
          ),
          const SizedBox(height: 32),
          FilledButton.icon(
            onPressed: game.beginRound,
            icon: const Icon(Icons.play_arrow_rounded),
            label: const Padding(
              padding: EdgeInsets.symmetric(vertical: 4),
              child: Text('شروع نوبت', style: TextStyle(fontSize: 18)),
            ),
          ),
        ],
      ),
    );
  }
}
