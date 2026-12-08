import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/utils/persian_digits.dart';
import '../../data/pantomime_word_book.dart';
import '../../logic/pantomime_game.dart';
import 'standings_list.dart';

/// Difficulty labels by level value.
const Map<int, String> kPantomimeLevelLabels = {
  3: 'آسان',
  6: 'متوسط',
  9: 'سخت',
};

/// Icons for the categories, by category id; unknown ids get a generic one.
const Map<String, IconData> kPantomimeCategoryIcons = {
  'movies': Icons.movie_rounded,
  'objects': Icons.category_rounded,
  'jobs': Icons.work_rounded,
};

/// "Hand the device to team X" screen: pick a category and a level, then start.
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

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
      children: [
        Column(
          children: [
            Text(
              'نوبت $turn از $total',
              style: textTheme.bodyLarge?.copyWith(color: muted),
            ),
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
          ],
        ),
        const SizedBox(height: 28),
        _SectionTitle('دسته‌بندی', textTheme),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.95,
          children: [
            for (final category in game.categories)
              _CategoryCard(
                category: category,
                selected: category.id == game.currentCategory?.id,
                onTap: () => game.selectTurn(
                  category: category,
                  level: game.currentLevel,
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),
        _SectionTitle('درجه سختی', textTheme),
        const SizedBox(height: 12),
        Row(
          children: [
            for (final level in kPantomimeLevels) ...[
              if (level != kPantomimeLevels.first) const SizedBox(width: 12),
              Expanded(
                child: _LevelCard(
                  level: level,
                  selected: level == game.currentLevel,
                  categoryChosen: game.currentCategory != null,
                  onTap: () => game.selectTurn(
                    category: game.currentCategory ?? game.categories.first,
                    level: level,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 28),
        FilledButton.icon(
          onPressed: game.hasTurnSelection ? game.beginRound : null,
          icon: const Icon(Icons.play_arrow_rounded),
          label: const Padding(
            padding: EdgeInsets.symmetric(vertical: 4),
            child: Text('شروع نوبت', style: TextStyle(fontSize: 18)),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'با فشردن دکمه، کارت اول نمایش داده می‌شود و زمان شروع می‌شود',
          textAlign: TextAlign.center,
          style: textTheme.bodySmall?.copyWith(color: muted),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text, this.textTheme);

  final String text;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Text(text, style: textTheme.titleLarge);
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.selected,
    required this.onTap,
  });

  final PantomimeCategory category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accent = selected ? AppColors.primary : AppColors.onSurfaceMuted;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.2)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.surfaceHigh,
            width: 2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              kPantomimeCategoryIcons[category.id] ?? Icons.style_rounded,
              size: 32,
              color: accent,
            ),
            const SizedBox(height: 8),
            Text(
              category.name,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.labelLarge?.copyWith(
                color: selected ? AppColors.onSurface : accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({
    required this.level,
    required this.selected,
    required this.categoryChosen,
    required this.onTap,
  });

  final int level;
  final bool selected;

  /// False until a category is chosen; the card is then dimmed and inert.
  final bool categoryChosen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accent = selected
        ? AppColors.tertiary
        : categoryChosen
        ? AppColors.onSurfaceMuted
        : AppColors.onSurfaceMuted.withValues(alpha: 0.4);

    return InkWell(
      onTap: categoryChosen ? onTap : null,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.tertiary.withValues(alpha: 0.2)
              : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? AppColors.tertiary : AppColors.surfaceHigh,
            width: 2,
          ),
        ),
        child: Column(
          children: [
            Text(
              PersianDigits.format(level),
              style: textTheme.headlineSmall?.copyWith(
                color: selected ? AppColors.onSurface : accent,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${kPantomimeLevelLabels[level]} · ${PersianDigits.format(level)} امتیاز',
              style: textTheme.labelMedium?.copyWith(color: accent),
            ),
          ],
        ),
      ),
    );
  }
}
