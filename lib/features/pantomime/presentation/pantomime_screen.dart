import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/utils/persian_digits.dart';
import '../data/pantomime_word_book.dart';
import '../logic/pantomime_game.dart';
import 'pantomime_setup_dialog.dart';
import 'widgets/pantomime_playing_view.dart';
import 'widgets/pantomime_ready_view.dart';
import 'widgets/pantomime_result_views.dart';

/// Entry point of the Pantomime game: setup -> rounds -> winner.
class PantomimeScreen extends StatefulWidget {
  const PantomimeScreen({super.key, this.loadBook = PantomimeWordBook.load});

  /// Reads the word list; injectable so tests can skip asset IO.
  final Future<PantomimeWordBook> Function() loadBook;

  @override
  State<PantomimeScreen> createState() => _PantomimeScreenState();
}

class _PantomimeScreenState extends State<PantomimeScreen> {
  late final Future<PantomimeWordBook> _book = widget.loadBook();
  PantomimeGame? _game;
  bool _setupShown = false;

  /// Book kept around for opening the setup dialog outside the builder.
  PantomimeWordBook? _bookForDialog;

  @override
  void dispose() {
    _game?.dispose();
    super.dispose();
  }

  void _showSetupDialog() {
    final book = _bookForDialog;
    if (book == null) return;
    _setupShown = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      // Same dark backdrop as the rest of the Pantomime screens.
      barrierColor: AppColors.background.withValues(alpha: 0.85),
      builder: (_) => PantomimeSetupDialog(
        onStart: (settings) => _start(book, settings),
      ),
    );
  }

  void _start(PantomimeWordBook book, PantomimeSettings settings) {
    setState(() => _game = PantomimeGame(settings, book));
  }

  /// Drops the current game and returns to the setup dialog.
  void _newGame() {
    setState(() {
      _game?.dispose();
      _game = null;
      _setupShown = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<PantomimeWordBook>(
      future: _book,
      builder: (context, snapshot) {
        final book = snapshot.data;
        if (book != null) {
          final game = _game;
          if (game != null) {
            return _GameShell(game: game, onClose: _newGame);
          }
          if (!_setupShown) {
            // Open the setup dialog once the word book has loaded.
            _bookForDialog = book;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _showSetupDialog();
            });
          }
        }

        final textTheme = Theme.of(context).textTheme;
        final error = snapshot.error;
        return Scaffold(
          appBar: AppBar(title: const Text('پانتومیم')),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: error != null
                  ? Text(
                      'بارگذاری کارت‌ها ممکن نشد',
                      textAlign: TextAlign.center,
                      style: textTheme.bodyLarge,
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(
                          width: 48,
                          height: 48,
                          child: CircularProgressIndicator(),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'در حال آماده‌سازی کارت‌ها…',
                          style: textTheme.bodyMedium?.copyWith(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }
}

/// Hosts the active game and switches between its phases.
class _GameShell extends StatelessWidget {
  const _GameShell({required this.game, required this.onClose});

  final PantomimeGame game;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: game,
      builder: (context, _) {
        // The final screen has its own scaffold without the close button.
        if (game.phase == PantomimePhase.finished) {
          return PantomimeWinnerView(
            game: game,
            onPlayAgain: game.restart,
            onNewGame: onClose,
          );
        }

        final playing = game.phase == PantomimePhase.playing;
        final title = playing
            ? '${game.currentTeam.name} · ${PersianDigits.format(game.roundScore)} امتیاز'
            : 'پانتومیم';

        return PopScope(
          canPop: !playing,
          child: Scaffold(
            appBar: AppBar(
              // The picker steps provide their own back button; showing the
              // implicit one here would duplicate it.
              automaticallyImplyLeading: false,
              title: Text(title),
              actions: [
                IconButton(
                  tooltip: 'خروج از بازی',
                  icon: const Icon(Icons.close_rounded),
                  onPressed: onClose,
                ),
              ],
            ),
            body: SafeArea(
              child: switch (game.phase) {
                PantomimePhase.ready => PantomimeReadyView(game: game),
                PantomimePhase.playing => PantomimePlayingView(game: game),
                PantomimePhase.roundEnded => PantomimeRoundResultView(
                  game: game,
                  onNext: game.nextRound,
                ),
                PantomimePhase.finished => const SizedBox.shrink(),
              },
            ),
          ),
        );
      },
    );
  }
}
