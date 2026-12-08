import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/utils/persian_digits.dart';
import '../../data/pantomime_word_book.dart';
import '../../logic/pantomime_game.dart';
import 'standings_list.dart';

/// Shared spacing between the elements of the Pantomime screens.
const double kPantomimeGap = 16;

/// Difficulty labels by level value.
const Map<int, String> kPantomimeLevelLabels = {
  3: 'آسان',
  6: 'متوسط',
  9: 'سخت',
};

/// Accent color of each level card.
const Map<int, Color> kPantomimeLevelColors = {
  3: Color(0xFF4CAF50),
  6: Color(0xFFFFB300),
  9: Color(0xFFE53935),
};

/// Emojis of the level cards.
const Map<int, String> kPantomimeLevelEmojis = {
  3: '😊',
  6: '🔥',
  9: '💀',
};

/// Fallback emoji for categories without an explicit one.
const String kPantomimeDefaultCategoryEmoji = '🎭';

/// Steps of the turn flow, from intro to level pick.
enum _TurnStep { intro, category, level }

/// Full-screen flow for starting a turn: intro -> category -> level.
class PantomimeReadyView extends StatefulWidget {
  const PantomimeReadyView({super.key, required this.game});

  final PantomimeGame game;

  @override
  State<PantomimeReadyView> createState() => _PantomimeReadyViewState();
}

class _PantomimeReadyViewState extends State<PantomimeReadyView> {
  _TurnStep _step = _TurnStep.intro;

  void _goBack() {
    setState(() {
      switch (_step) {
        case _TurnStep.level:
          _step = _TurnStep.category;
        case _TurnStep.category || _TurnStep.intro:
          _step = _TurnStep.intro;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final game = widget.game;
    return switch (_step) {
      _TurnStep.intro => _TurnIntroScreen(
        game: game,
        onContinue: () => setState(() => _step = _TurnStep.category),
      ),
      _TurnStep.category => _CategoryPickerScreen(
        game: game,
        onBack: _goBack,
        onPick: () => setState(() => _step = _TurnStep.level),
      ),
      _TurnStep.level => _LevelPickerScreen(
        game: game,
        onBack: _goBack,
        onPick: () => setState(() {}),
      ),
    };
  }
}

/// Step 1: big team name, round number, scores, continue button.
class _TurnIntroScreen extends StatelessWidget {
  const _TurnIntroScreen({required this.game, required this.onContinue});

  final PantomimeGame game;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final team = game.currentTeam;
    final color = teamColor(game, team);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'نوبت تیم',
                    style: textTheme.titleLarge?.copyWith(
                      color: muted,
                      fontSize: 22,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 36,
                      vertical: 20,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(color: color, width: 2),
                    ),
                    child: Text(
                      team.name,
                      style: textTheme.displaySmall?.copyWith(
                        color: color,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'راند ${PersianDigits.format(game.roundNumber)}',
                    style: textTheme.headlineSmall?.copyWith(
                      color: muted,
                      fontSize: 22,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 24,
                    runSpacing: 12,
                    children: [
                      for (final (index, t) in game.teams.indexed) ...[
                        if (index > 0) ...[
                          const SizedBox(width: 24),
                          Text(
                            '·',
                            style: textTheme.titleLarge?.copyWith(color: muted),
                          ),
                          const SizedBox(width: 24),
                        ],
                        Column(
                          children: [
                            Text(
                              t.name,
                              style: textTheme.bodyLarge?.copyWith(
                                color: teamColor(game, t),
                              ),
                            ),
                            Text(
                              PersianDigits.format(t.score),
                              style: textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),
          FilledButton.icon(
            onPressed: onContinue,
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: Text('ادامه', style: TextStyle(fontSize: 18)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Step 2: searchable 3-column grid of category cards.
class _CategoryPickerScreen extends StatefulWidget {
  const _CategoryPickerScreen({
    required this.game,
    required this.onBack,
    required this.onPick,
  });

  final PantomimeGame game;
  final VoidCallback onBack;

  /// Called after a category is selected.
  final VoidCallback onPick;

  @override
  State<_CategoryPickerScreen> createState() => _CategoryPickerScreenState();
}

class _CategoryPickerScreenState extends State<_CategoryPickerScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final categories = [
      for (final category in widget.game.categories)
        if (category.name.contains(_query)) category,
    ];

    return Column(
      children: [
        _StepHeader(title: 'دسته‌بندی را انتخاب کنید', onBack: widget.onBack),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: TextField(
            onChanged: (value) => setState(() => _query = value.trim()),
            decoration: const InputDecoration(
              hintText: 'جستجوی دسته‌بندی…',
              prefixIcon: Icon(Icons.search_rounded),
            ),
          ),
        ),
        Expanded(
          child: categories.isEmpty
              ? Center(
                  child: Text(
                    'دسته‌ای پیدا نشد',
                    style: textTheme.bodyLarge?.copyWith(color: muted),
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 16,
                    crossAxisSpacing: 16,
                    childAspectRatio: 0.9,
                  ),
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    return _CategoryCard(
                      category: category,
                      accent: AppColors.accents[index % AppColors.accents.length],
                      selected: category.id == widget.game.currentCategory?.id,
                      onTap: () {
                        widget.game.selectTurn(
                          category: category,
                          level: widget.game.currentLevel,
                        );
                        widget.onPick();
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}

/// Step 3: three big level cards, then the start button.
class _LevelPickerScreen extends StatelessWidget {
  const _LevelPickerScreen({required this.game, required this.onBack, required this.onPick});

  final PantomimeGame game;
  final VoidCallback onBack;

  /// Called after a level is selected, to refresh the selection highlight.
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final category = game.currentCategory ?? game.categories.first;

    return Column(
      children: [
        _StepHeader(title: 'درجه سختی را انتخاب کنید', onBack: onBack),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              'دسته: ${category.name}',
              style: textTheme.bodyMedium?.copyWith(color: muted),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            children: [
              for (final level in kPantomimeLevels) ...[
                _LevelCard(
                  level: level,
                  selected: level == game.currentLevel,
                  onTap: () {
                    game.selectTurn(category: category, level: level);
                    onPick();
                  },
                ),
                const SizedBox(height: 16),
              ],
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            children: [
              FilledButton.icon(
                onPressed: game.hasTurnSelection ? game.beginRound : null,
                icon: const Icon(Icons.play_arrow_rounded),
                label: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Text('شروع نوبت', style: TextStyle(fontSize: 18)),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'با فشردن دکمه، کارت اول نمایش داده می‌شود و زمان شروع می‌شود',
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(color: muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Shared header with the single back button for picker steps.
class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.title, required this.onBack});

  final String title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          IconButton(
            tooltip: 'بازگشت',
            icon: const Icon(Icons.arrow_forward_rounded),
            onPressed: onBack,
          ),
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: textTheme.titleLarge?.copyWith(fontSize: 22),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  const _CategoryCard({
    required this.category,
    required this.accent,
    required this.selected,
    required this.onTap,
  });

  final PantomimeCategory category;
  final Color accent;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          // Soft gradient of the card's own accent colour, with white text
          // on top for strong contrast.
          gradient: LinearGradient(
            begin: AlignmentDirectional.topStart,
            end: AlignmentDirectional.bottomEnd,
            colors: [
              accent.withValues(alpha: selected ? 0.95 : 0.70),
              accent.withValues(alpha: selected ? 0.70 : 0.45),
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? Colors.white : accent.withValues(alpha: 0.6),
            width: selected ? 3 : 2,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              category.emoji ?? kPantomimeDefaultCategoryEmoji,
              style: const TextStyle(fontSize: 36),
            ),
            const SizedBox(height: 8),
            Flexible(
              child: Text(
                category.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyMedium?.copyWith(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  height: 1.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.level, required this.selected, required this.onTap});

  final int level;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final accent = kPantomimeLevelColors[level]!;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 20),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.25)
              : accent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: selected ? accent : accent.withValues(alpha: 0.4),
            width: selected ? 3 : 2,
          ),
        ),
        child: Row(
          children: [
            const SizedBox(width: 20),
            Text(kPantomimeLevelEmojis[level]!, style: const TextStyle(fontSize: 40)),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    kPantomimeLevelLabels[level]!,
                    style: textTheme.titleLarge?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${PersianDigits.format(level)} امتیاز به ازای هر کارت',
                    style: textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle_rounded, color: accent, size: 32),
            const SizedBox(width: 20),
          ],
        ),
      ),
    );
  }
}
