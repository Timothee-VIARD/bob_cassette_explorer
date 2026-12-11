import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/models/eeprom_dump.dart';
import '../../core/providers.dart';
import '../../shared/dialogs/error_banner.dart';
import '../compare/compare_provider.dart';
import '../decoder/cassette_style.dart';
import '../home/navigation_provider.dart';
import '../reader/reader_provider.dart';
import 'history_provider.dart';

final _dateFormat = DateFormat('dd/MM/yyyy · HH:mm:ss');

/// Module Historique (section 5) : liste des lectures, avec le type de
/// cassette et les lavages restants de chacune.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(historyProvider);
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Historique', style: theme.textTheme.headlineSmall),
                    Text(
                      'Chaque lecture et chaque écriture est enregistrée automatiquement.',
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Actualiser',
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.read(historyProvider.notifier).refresh(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: historyAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Align(
                alignment: Alignment.topCenter,
                child: ErrorBanner(message: 'Impossible de lire l\'historique : $e'),
              ),
              data: (entries) {
                if (entries.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.history, size: 56, color: theme.colorScheme.outline),
                        const SizedBox(height: 12),
                        const Text('Aucune lecture enregistrée pour le moment.'),
                      ],
                    ),
                  );
                }
                return Card(
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const Divider(height: 1, indent: 72),
                    itemBuilder: (context, index) => _HistoryTile(entry: entries[index]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _HistoryTile extends ConsumerWidget {
  const _HistoryTile({required this.entry});
  final HistoryEntry entry;

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final dump = await ref.read(historyProvider.notifier).open(entry);
    ref.read(readerProvider.notifier).loadExisting(dump);
    ref.read(currentTabProvider.notifier).state = AppTab.cassette;
  }

  Future<void> _useForCompare(BuildContext context, WidgetRef ref, bool asA) async {
    final dump = await ref.read(historyProvider.notifier).open(entry);
    final notifier = ref.read(compareProvider.notifier);
    asA ? notifier.setDumpA(dump) : notifier.setDumpB(dump);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Défini comme dump ${asA ? 'A' : 'B'}.'),
        action: SnackBarAction(
          label: 'Ouvrir la comparaison',
          onPressed: () => ref.read(currentTabProvider.notifier).state = AppTab.compare,
        ),
      ),
    );
  }

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final ok = await showConfirmDialog(
      context,
      icon: Icons.delete_outline,
      title: 'Supprimer cette lecture ?',
      message: '${entry.fileName}\n\nLe fichier sera définitivement supprimé.',
      confirmLabel: 'Supprimer',
      destructive: true,
    );
    if (ok) await ref.read(historyProvider.notifier).delete(entry);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final summary = _DumpSummary.of(context, ref, entry.dump);

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: summary.color.withValues(alpha: 0.15),
        child: Icon(summary.icon, color: summary.color),
      ),
      title: Text(summary.title),
      subtitle: Text('${_dateFormat.format(entry.modified)} · ${entry.fileName}'),
      onTap: entry.dump == null ? null : () => _open(context, ref),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            onPressed: entry.dump == null ? null : () => _open(context, ref),
            child: const Text('Ouvrir'),
          ),
          MenuAnchor(
            builder: (context, controller, _) => IconButton(
              tooltip: 'Plus d\'actions',
              icon: const Icon(Icons.more_vert),
              onPressed: () => controller.isOpen ? controller.close() : controller.open(),
            ),
            menuChildren: [
              MenuItemButton(
                leadingIcon: const Icon(Icons.compare_arrows),
                onPressed: entry.dump == null ? null : () => _useForCompare(context, ref, true),
                child: const Text('Comparer : dump A (avant)'),
              ),
              MenuItemButton(
                leadingIcon: const Icon(Icons.compare_arrows),
                onPressed: entry.dump == null ? null : () => _useForCompare(context, ref, false),
                child: const Text('Comparer : dump B (après)'),
              ),
              const Divider(height: 1),
              MenuItemButton(
                leadingIcon: Icon(Icons.delete_outline, color: theme.colorScheme.error),
                onPressed: () => _delete(context, ref),
                child: Text('Supprimer', style: TextStyle(color: theme.colorScheme.error)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Resume lisible d'un dump : "Pop · 12 lavages restants".
class _DumpSummary {
  const _DumpSummary(this.title, this.icon, this.color);
  final String title;
  final IconData icon;
  final Color color;

  static _DumpSummary of(BuildContext context, WidgetRef ref, EepromDump? dump) {
    if (dump == null) {
      return const _DumpSummary('Fichier illisible', Icons.broken_image_outlined, Colors.grey);
    }
    final info = ref.read(decoderServiceProvider).decode(dump);
    final scheme = Theme.of(context).colorScheme;
    final type = info.cassetteType;
    return _DumpSummary(
      '${type.displayName} · ${info.washCount} '
          '${info.washCount <= 1 ? 'lavage restant' : 'lavages restants'}',
      type.icon,
      type.color(scheme),
    );
  }
}

/// Fenetre de selection d'une lecture de l'historique (utilisee par le
/// module Comparaison). Retourne le dump choisi, ou `null`.
Future<EepromDump?> showHistoryPicker(BuildContext context, WidgetRef ref) {
  ref.read(historyProvider.notifier).refresh();
  return showDialog<EepromDump>(
    context: context,
    builder: (context) => Consumer(
      builder: (context, ref, _) {
        final historyAsync = ref.watch(historyProvider);
        return AlertDialog(
          title: const Text('Choisir une lecture'),
          content: SizedBox(
            width: 520,
            height: 420,
            child: historyAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => ErrorBanner(message: '$e'),
              data: (entries) {
                final readable = entries.where((e) => e.dump != null).toList();
                if (readable.isEmpty) {
                  return const Center(child: Text('Aucune lecture enregistrée.'));
                }
                return ListView.builder(
                  itemCount: readable.length,
                  itemBuilder: (context, index) {
                    final entry = readable[index];
                    final summary = _DumpSummary.of(context, ref, entry.dump);
                    return ListTile(
                      leading: Icon(summary.icon, color: summary.color),
                      title: Text(summary.title),
                      subtitle: Text(_dateFormat.format(entry.modified)),
                      onTap: () => Navigator.of(context).pop(entry.dump),
                    );
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Annuler'),
            ),
          ],
        );
      },
    ),
  );
}
