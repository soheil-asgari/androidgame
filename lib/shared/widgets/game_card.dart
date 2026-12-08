import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Static description of a game shown on the home screen.
class GameCardData {
  const GameCardData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.colorIndex,
  });

  final String title;
  final String subtitle;
  final IconData icon;

  /// Index into [AppColors.accents].
  final int colorIndex;
}

/// Vibrant gradient card representing a single game.
class GameCard extends StatelessWidget {
  const GameCard({super.key, required this.data, required this.onTap});

  final GameCardData data;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accents[data.colorIndex % AppColors.accents.length];
    final textTheme = Theme.of(context).textTheme;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          height: 150,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: AlignmentDirectional.centerStart,
              end: AlignmentDirectional.centerEnd,
              colors: [accent.withValues(alpha: 0.95), accent.withValues(alpha: 0.45)],
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(data.icon, color: Colors.white, size: 34),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data.title,
                      style: textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontSize: 26,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      data.subtitle,
                      style: textTheme.bodyMedium?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_left_rounded, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
