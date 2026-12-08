import 'package:flutter/material.dart';

import '../../../shared/utils/persian_digits.dart';
import '../logic/pantomime_game.dart';

/// Small setup dialog: team count, round count and round time.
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
  int _roundSeconds = 60;

  void _start() {
    final names = [
      for (var i = 0; i < _teamCount; i++) 'تیم ${PersianDigits.format(i + 1)}',
    ];
    Navigator.of(context).pop();
    widget.onStart(
      PantomimeSettings(
        teamNames: names,
        roundSeconds: _roundSeconds,
        roundCount: _roundCount,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AlertDialog(
      title: const Text('پانتومیم'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _StepperRow(
            label: 'تعداد تیم‌ها',
            value: _teamCount,
            min: _minTeams,
            max: _maxTeams,
            format: PersianDigits.format,
            onChanged: (v) => setState(() => _teamCount = v),
          ),
          const SizedBox(height: 12),
          _StepperRow(
            label: 'تعداد دورها',
            value: _roundCount,
            min: _minRounds,
            max: _maxRounds,
            format: PersianDigits.format,
            onChanged: (v) => setState(() => _roundCount = v),
          ),
          const SizedBox(height: 12),
          Text('زمان هر نوبت', style: textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final seconds in kPantomimeRoundOptions)
                ChoiceChip(
                  label: Text('${PersianDigits.format(seconds)} ثانیه'),
                  selected: _roundSeconds == seconds,
                  onSelected: (_) => setState(() => _roundSeconds = seconds),
                ),
            ],
          ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: _start,
          child: const Text('شروع بازی'),
        ),
      ],
    );
  }
}

/// A label with a minus/plus stepper around the current value.
class _StepperRow extends StatelessWidget {
  const _StepperRow({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.format,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final String Function(int) format;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(label)),
        IconButton(
          tooltip: 'کمتر',
          icon: const Icon(Icons.remove_circle_outline_rounded),
          onPressed: value > min ? () => onChanged(value - 1) : null,
        ),
        Text(format(value), style: Theme.of(context).textTheme.titleLarge),
        IconButton(
          tooltip: 'بیشتر',
          icon: const Icon(Icons.add_circle_outline_rounded),
          onPressed: value < max ? () => onChanged(value + 1) : null,
        ),
      ],
    );
  }
}
