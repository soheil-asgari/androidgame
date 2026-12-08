import 'package:flutter/material.dart';

import '../../../shared/utils/persian_digits.dart';
import '../data/pantomime_word_book.dart';
import '../logic/pantomime_game.dart';

/// Setup step: number of teams, their names and the round length.
class PantomimeSetup extends StatefulWidget {
  const PantomimeSetup({super.key, required this.book, required this.onStart});

  final PantomimeWordBook book;
  final ValueChanged<PantomimeSettings> onStart;

  @override
  State<PantomimeSetup> createState() => _PantomimeSetupState();
}

class _PantomimeSetupState extends State<PantomimeSetup> {
  static const int _maxTeams = 4;
  int _teamCount = 2;
  int _roundSeconds = 60;
  final List<TextEditingController> _nameControllers = List.generate(
    _maxTeams,
    (i) => TextEditingController(text: 'تیم ${PersianDigits.format(i + 1)}'),
  );

  @override
  void dispose() {
    for (final controller in _nameControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _start() {
    final names = [
      for (var i = 0; i < _teamCount; i++)
        _nameControllers[i].text.trim().isEmpty
            ? 'تیم ${PersianDigits.format(i + 1)}'
            : _nameControllers[i].text.trim(),
    ];
    widget.onStart(
      PantomimeSettings(teamNames: names, roundSeconds: _roundSeconds),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final categories = widget.book.categories.map((c) => c.name).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('پانتومیم')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          children: [
            Text('تنظیمات بازی', style: textTheme.headlineMedium),
            const SizedBox(height: 4),
            Text(
              '${PersianDigits.format(widget.book.words.length)} کارت از ${categories.join('، ')}',
              style: textTheme.bodyMedium?.copyWith(color: muted),
            ),
            const SizedBox(height: 24),
            _SectionTitle('تعداد تیم‌ها', textTheme),
            Wrap(
              spacing: 10,
              children: [
                for (var count = 2; count <= _maxTeams; count++)
                  ChoiceChip(
                    label: Text('${PersianDigits.format(count)} تیم'),
                    selected: _teamCount == count,
                    onSelected: (_) => setState(() => _teamCount = count),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            _SectionTitle('نام تیم‌ها', textTheme),
            for (var i = 0; i < _maxTeams; i++)
              if (i < _teamCount) ...[
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                    controller: _nameControllers[i],
                    textInputAction: i == _teamCount - 1
                        ? TextInputAction.done
                        : TextInputAction.next,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.groups_rounded),
                      hintText: 'نام تیم ${PersianDigits.format(i + 1)}',
                    ),
                  ),
                ),
              ],
            const SizedBox(height: 12),
            _SectionTitle('زمان هر نوبت', textTheme),
            Wrap(
              spacing: 10,
              children: [
                for (final seconds in kPantomimeRoundOptions)
                  ChoiceChip(
                    label: Text('${PersianDigits.format(seconds)} ثانیه'),
                    selected: _roundSeconds == seconds,
                    onSelected: (_) => setState(() => _roundSeconds = seconds),
                  ),
              ],
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: _start,
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: Text('شروع بازی', style: TextStyle(fontSize: 18)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title, this.textTheme);

  final String title;
  final TextTheme textTheme;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(title, style: textTheme.titleMedium),
    );
  }
}
