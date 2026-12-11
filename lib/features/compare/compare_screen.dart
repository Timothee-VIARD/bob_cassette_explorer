import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../app/theme/app_theme.dart';
import '../../core/models/comparison_result.dart';
import '../../core/models/eeprom_dump.dart';
import '../../core/providers.dart';
import '../../shared/cards/section_card.dart';
import '../../shared/dialogs/error_banner.dart';
import '../decoder/bob_cassette_info.dart';
import '../decoder/cassette_style.dart';
import '../hex_viewer/hex_viewer_widget.dart';
import '../history/history_screen.dart';
import '../reader/reader_provider.dart';
import 'compare_provider.dart';

/// Module Comparaison (section 5) : Dump A (avant) / Dump B (apres).
/// La comparaison est automatique des que les deux dumps sont choisis, et
/// les differences sont traduites en clair (ex. lavages 12 → 30).
class CompareScreen extends ConsumerWidget {
  const CompareScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(compareProvider);
    final notifier = ref.read(compareProvider.notifier);
    final theme = Theme.of(context);
    final result = state.result;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Comparaison', style: theme.textTheme.headlineSmall),
          Text(
            'Choisissez deux lectures : les différences s\'affichent automatiquement.',
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _DumpSlot(
                    title: 'A · Avant',
                    dump: state.dumpA,
                    onPicked: notifier.setDumpA,
                    onClear: notifier.clearA,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Center(
                    child: IconButton.outlined(
                      tooltip: 'Inverser A et B',
                      onPressed: (state.dumpA != null || state.dumpB != null)
                          ? notifier.swap
                          : null,
                      icon: const Icon(Icons.swap_horiz),
                    ),
                  ),
                ),
                Expanded(
                  child: _DumpSlot(
                    title: 'B · Après',
                    dump: state.dumpB,
                    onPicked: notifier.setDumpB,
                    onClear: notifier.clearB,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (result == null)
            const Expanded(
              child: Center(child: Text('Sélectionnez un dump A et un dump B.')),
            )
          else if (result.areIdentical)
            const ErrorBanner(
              severity: BannerSeverity.success,
              message: 'Les deux dumps sont identiques.',
            )
          else
            Expanded(child: _ResultView(result: result)),
        ],
      ),
    );
  }
}

class _ResultView extends ConsumerWidget {
  const _ResultView({required this.result});
  final ComparisonResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final decoder = ref.watch(decoderServiceProvider);
    final infoA = decoder.decode(result.dumpA);
    final infoB = decoder.decode(result.dumpB);
    final changes = _describeChanges(infoA, infoB);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ErrorBanner(
          severity: BannerSeverity.info,
          message: '${result.differenceCount} octet(s) différent(s)'
              '${changes.isEmpty ? '' : ' — ${changes.join(' · ')}'}',
        ),
        const SizedBox(height: 16),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                flex: 2,
                child: SectionCard(
                  title: 'Dump B — différences surlignées',
                  icon: Icons.grid_view,
                  expandChild: true,
                  child: HexViewerWidget(
                    bytes: result.dumpB.bytes,
                    compareBytes: result.dumpA.bytes,
                    regions: cassetteHexRegions(decoder, infoB),
                    highlightedOffsets: result.differences.map((d) => d.address).toSet(),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: SectionCard(
                  title: 'Détail des différences',
                  icon: Icons.list_alt,
                  expandChild: true,
                  child: ListView.separated(
                    itemCount: result.differences.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final diff = result.differences[index];
                      final field = decoder.fieldAt(diff.address, infoB);
                      final mono = AppTheme.mono(theme.textTheme.bodyMedium);
                      return ListTile(
                        dense: true,
                        leading: field == null
                            ? null
                            : Icon(Icons.label, size: 16, color: cassetteFieldColor(field.kind)),
                        title: Text(diff.addressHex, style: mono),
                        subtitle: field == null ? null : Text(field.name),
                        trailing: Text(
                          '${diff.beforeHex} → ${diff.afterHex}',
                          style: mono.copyWith(
                            color: theme.colorScheme.error,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<String> _describeChanges(BobCassetteInfo a, BobCassetteInfo b) {
    return [
      if (a.uuid != b.uuid) 'cassettes différentes (UUID)',
      if (a.cassetteType != b.cassetteType)
        'type ${a.cassetteType.displayName} → ${b.cassetteType.displayName}',
      if (a.washCount != b.washCount) 'lavages restants ${a.washCount} → ${b.washCount}',
    ];
  }
}

class _DumpSlot extends ConsumerWidget {
  const _DumpSlot({
    required this.title,
    required this.dump,
    required this.onPicked,
    required this.onClear,
  });

  final String title;
  final EepromDump? dump;
  final ValueChanged<EepromDump> onPicked;
  final VoidCallback onClear;

  Future<void> _pickFile(BuildContext context, WidgetRef ref) async {
    final file = await openFile(acceptedTypeGroups: [
      const XTypeGroup(label: 'Dump EEPROM', extensions: ['bin', 'hex', 'json']),
    ]);
    if (file == null) return;
    try {
      onPicked(await ref.read(dumpStorageProvider).loadFrom(file.path));
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Fichier illisible : $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final current = ref.watch(readerProvider.select((s) => s.currentDump));
    final d = dump;

    Widget body;
    if (d == null) {
      body = Text('Aucun dump sélectionné',
          style: TextStyle(color: theme.colorScheme.onSurfaceVariant));
    } else {
      final info = ref.read(decoderServiceProvider).decode(d);
      final type = info.cassetteType;
      body = Row(
        children: [
          Icon(type.icon, color: type.color(theme.colorScheme)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${type.displayName} · ${info.washCount} lavage(s) restant(s)',
                    style: theme.textTheme.titleSmall),
                Text(
                  DateFormat('dd/MM/yyyy HH:mm:ss').format(d.capturedAt),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Retirer',
            visualDensity: VisualDensity.compact,
            onPressed: onClear,
            icon: const Icon(Icons.close),
          ),
        ],
      );
    }

    return SectionCard(
      title: title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: 44, child: Align(alignment: Alignment.centerLeft, child: body)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: current == null ? null : () => onPicked(current),
                icon: const Icon(Icons.inventory_2_outlined, size: 18),
                label: const Text('Cassette actuelle'),
              ),
              OutlinedButton.icon(
                onPressed: () async {
                  final picked = await showHistoryPicker(context, ref);
                  if (picked != null) onPicked(picked);
                },
                icon: const Icon(Icons.history, size: 18),
                label: const Text('Historique…'),
              ),
              TextButton.icon(
                onPressed: () => _pickFile(context, ref),
                icon: const Icon(Icons.folder_open, size: 18),
                label: const Text('Fichier…'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
