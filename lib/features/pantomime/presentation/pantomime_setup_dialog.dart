import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/utils/persian_digits.dart';
import '../logic/pantomime_game.dart';

/// Setup dialog: team count and round count, then start.
class PantomimeSetupDialog extends StatefulWidget {
  const PantomimeSetupDialog({super.key, required this.onStart});

  final ValueChanged<PantomimeSettings> onStart;

  @override
  State<PantomimeSetupDialog> createState() => _PantomimeSetupDialogState();
}

class _PantomimeSetupDialogState extends State<PantomimeSetupDialog> {
  static const int _minTeams = 2;
  static const int _maxTeams = 4;
  static const int _minRounds = 1;
  static const int _maxRounds = 5;

  int _teamCount = 2;
  int _roundCount = 1;

  void _start() {
    final names = [
      for (var i = 0; i < _teamCount; i++) 'تیم ${PersianDigits.format(i + 1)}',
    ];
    Navigator.of(context).pop();
    widget.onStart(
      PantomimeSettings(teamNames: names, roundCount: _roundCount),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width - 32;

    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Container(
        width: width.clamp(0, 420),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'پانتومیم',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 24),
            _StepperRow(
              label: 'تعداد تیم‌ها',
              value: _teamCount,
              min: _minTeams,
              max: _maxTeams,
              onChanged: (v) => setState(() => _teamCount = v),
            ),
            const SizedBox(height: 16),
            _StepperRow(
              label: 'تعداد دورها',
              value: _roundCount,
              min: _minRounds,
              max: _maxRounds,
              onChanged: (v) => setState(() => _roundCount = v),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _start,
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                textStyle: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              child: const Text('شروع بازی'),
            ),
          ],
        ),
      ),
    );
  }
}

/// A label above a large minus/value/plus stepper.
class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          textAlign: TextAlign.center,
          style: textTheme.titleMedium?.copyWith(
            color: AppColors.onSurfaceMuted,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _StepButton(
              icon: Icons.remove_rounded,
              tooltip: 'کمتر',
              onPressed: value > min ? () => onChanged(value - 1) : null,
            ),
            Expanded(
              child: Text(
                PersianDigits.format(value),
                textAlign: TextAlign.center,
                style: textTheme.displayMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            _StepButton(
              icon: Icons.add_rounded,
              tooltip: 'بیشتر',
              onPressed: value < max ? () => onChanged(value + 1) : null,
            ),
          ],
        ),
      ],
    );
  }
}

/// A large circular plus/minus button.
class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: IconButton.filledTonal(
        onPressed: onPressed,
        iconSize: 32,
        style: IconButton.styleFrom(
          backgroundColor: AppColors.surfaceHigh,
          foregroundColor: AppColors.onSurface,
          minimumSize: const Size(56, 56),
        ),
        icon: Icon(icon),
      ),
    );
  }
}
