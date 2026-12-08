import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/utils/persian_digits.dart';
import '../../data/pantomime_word_book.dart';
import '../../logic/pantomime_game.dart';

/// Active turn: the word card, the countdown and the correct/skip buttons.
class PantomimePlayingView extends StatelessWidget {
  const PantomimePlayingView({super.key, required this.game});

  final PantomimeGame game;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final word = game.currentWord;
    final urgent = game.remainingSeconds <= 5;
    final timerColor = urgent ? AppColors.secondary : AppColors.onSurface;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        children: [
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              child: _WordCard(key: ValueKey(word?.text), word: word),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            PersianDigits.clock(game.remainingSeconds),
            style: textTheme.displaySmall?.copyWith(
              color: timerColor,
              fontWeight: FontWeight.w800,
              fontFeatures: const [FontFeature.enable('tnum')],
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: game.remainingSeconds / game.roundSeconds,
              minHeight: 10,
              color: timerColor,
              backgroundColor: AppColors.surfaceHigh,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: game.markCorrect,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.lime,
                    foregroundColor: Colors.black,
                  ),
                  icon: const Icon(Icons.check_rounded),
                  label: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text('درست', style: TextStyle(fontSize: 20)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.tonal(
                  onPressed: game.skipWord,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.surfaceHigh,
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Text(
                      'رد شدن',
                      style: TextStyle(
                        fontSize: 20,
                        color: AppColors.onSurface,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'کلمه را نشان نده، فقط با حرکت بازی کن!',
            style: textTheme.bodySmall?.copyWith(color: muted),
          ),
        ],
      ),
    );
  }
}

class _WordCard extends StatelessWidget {
  const _WordCard({super.key, required this.word});

  final PantomimeWord? word;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.surfaceHigh, width: 2),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _CardTag(
                text: word?.categoryName ?? '',
                color: AppColors.primary,
              ),
              _CardTag(
                text: word == null
                    ? ''
                    : '${PersianDigits.format(word!.level)} امتیاز',
                color: AppColors.tertiary,
              ),
            ],
          ),
          const SizedBox(height: 24),
          Text(
            word?.text ?? '',
            textAlign: TextAlign.center,
            style: textTheme.headlineLarge?.copyWith(
              fontWeight: FontWeight.w800,
              fontSize: 36,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _CardTag extends StatelessWidget {
  const _CardTag({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color),
      ),
    );
  }
}
