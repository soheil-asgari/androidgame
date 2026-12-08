import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/utils/persian_digits.dart';
import '../../logic/pantomime_game.dart';

/// Accent colour of a team, by its index in the game.
Color teamColor(PantomimeGame game, PantomimeTeam team) {
  final index = game.teams.indexOf(team);
  return AppColors.accents[index % AppColors.accents.length];
}

/// Teams with their running total, highest score first.
class StandingsList extends StatelessWidget {
  const StandingsList({super.key, required this.game, this.highlight});

  final PantomimeGame game;

  /// Team shown with an accent background, e.g. the one that just played.
  final PantomimeTeam? highlight;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final ranked = List<PantomimeTeam>.of(game.teams)
      ..sort((a, b) => b.score.compareTo(a.score));

    return Column(
      children: [
        for (var rank = 0; rank < ranked.length; rank++)
          _StandingsRow(
            game: game,
            team: ranked[rank],
            rank: rank + 1,
            highlighted: ranked[rank] == highlight,
            textTheme: textTheme,
          ),
      ],
    );
  }
}

class _StandingsRow extends StatelessWidget {
  const _StandingsRow({
    required this.game,
    required this.team,
    required this.rank,
    required this.highlighted,
    required this.textTheme,
  });

  final PantomimeGame game;
  final PantomimeTeam team;
  final int rank;
  final bool highlighted;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    final color = teamColor(game, team);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: highlighted ? color.withValues(alpha: 0.22) : AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: highlighted ? color : Colors.transparent),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: color,
            child: Text(
              PersianDigits.format(rank),
              style: textTheme.labelLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              team.name,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Text(
            '${PersianDigits.format(team.score)} امتیاز',
            style: textTheme.titleMedium?.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
