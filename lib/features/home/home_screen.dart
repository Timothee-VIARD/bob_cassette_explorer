import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../compare/compare_screen.dart';
import '../connection/connection_provider.dart';
import '../connection/connection_screen.dart';
import '../history/history_screen.dart';
import '../reader/reader_provider.dart';
import '../reader/reader_screen.dart';
import '../settings/settings_screen.dart';
import 'navigation_provider.dart';

/// Coquille de navigation principale (Responsive Desktop, section 8).
///
/// - NavigationRail pour les modules ;
/// - barre superieure avec l'etat de connexion toujours visible et un
///   bouton de lecture rapide ;
/// - raccourci clavier F5 / Ctrl+R pour lire la cassette.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Widget _screenFor(AppTab tab) {
    switch (tab) {
      case AppTab.connection:
        return const ConnectionScreen();
      case AppTab.cassette:
        return const ReaderScreen();
      case AppTab.compare:
        return const CompareScreen();
      case AppTab.history:
        return const HistoryScreen();
      case AppTab.settings:
        return const SettingsScreen();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tab = ref.watch(currentTabProvider);

    void quickRead() {
      final connected = ref.read(connectionProvider).isConnected;
      final reader = ref.read(readerProvider);
      if (!connected || reader.isReading || reader.isWriting) return;
      ref.read(currentTabProvider.notifier).state = AppTab.cassette;
      ref.read(readerProvider.notifier).readOnce();
    }

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.f5): quickRead,
        const SingleActivator(LogicalKeyboardKey.keyR, control: true): quickRead,
      },
      child: Focus(
        autofocus: true,
        child: Scaffold(
          appBar: AppBar(
            title: const Row(
              children: [
                Icon(Icons.local_laundry_service_outlined),
                SizedBox(width: 12),
                Text(AppConstants.appName),
              ],
            ),
            actions: [
              _QuickReadButton(onPressed: quickRead),
              const SizedBox(width: 8),
              const _ConnectionPill(),
              const SizedBox(width: 16),
            ],
          ),
          body: Row(
            children: [
              NavigationRail(
                selectedIndex: tab.index,
                onDestinationSelected: (index) =>
                    ref.read(currentTabProvider.notifier).state = AppTab.values[index],
                labelType: NavigationRailLabelType.all,
                destinations: [
                  for (final t in AppTab.values)
                    NavigationRailDestination(
                      icon: Icon(t.icon),
                      selectedIcon: Icon(t.selectedIcon),
                      label: Text(t.label),
                    ),
                ],
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 150),
                  child: KeyedSubtree(key: ValueKey(tab), child: _screenFor(tab)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickReadButton extends ConsumerWidget {
  const _QuickReadButton({required this.onPressed});
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connected = ref.watch(connectionProvider.select((s) => s.isConnected));
    final busy = ref.watch(readerProvider.select((s) => s.isReading || s.isWriting));
    if (!connected) return const SizedBox.shrink();
    return Tooltip(
      message: 'Lire la cassette (F5)',
      child: FilledButton.tonalIcon(
        onPressed: busy ? null : onPressed,
        icon: busy
            ? const SizedBox(
                width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
            : const Icon(Icons.refresh),
        label: const Text('Lire'),
      ),
    );
  }
}

/// Indicateur de connexion toujours visible ; un clic ouvre l'onglet
/// Connexion.
class _ConnectionPill extends ConsumerWidget {
  const _ConnectionPill();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(connectionProvider);
    final scheme = Theme.of(context).colorScheme;

    final Color dot;
    final String text;
    if (state.isConnecting) {
      dot = Colors.orange;
      text = 'Connexion…';
    } else if (state.isConnected) {
      dot = Colors.green;
      text = 'Connecté · ${state.selectedPort ?? ''}';
    } else {
      dot = scheme.outline;
      text = 'Non connecté';
    }

    return Tooltip(
      message: 'Ouvrir l\'onglet Connexion',
      child: ActionChip(
        avatar: Icon(Icons.circle, size: 10, color: dot),
        label: Text(text),
        onPressed: () => ref.read(currentTabProvider.notifier).state = AppTab.connection,
      ),
    );
  }
}
