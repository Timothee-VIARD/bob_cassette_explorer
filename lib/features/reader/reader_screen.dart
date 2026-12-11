import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/models/eeprom_dump.dart';
import '../../core/providers.dart';
import '../../shared/buttons/primary_button.dart';
import '../../shared/cards/section_card.dart';
import '../../shared/dialogs/error_banner.dart';
import '../compare/compare_provider.dart';
import '../connection/connection_provider.dart';
import '../decoder/cassette_style.dart';
import '../decoder/decoder_info_card.dart';
import '../decoder/wash_count_editor.dart';
import '../hex_viewer/hex_viewer_widget.dart';
import '../home/navigation_provider.dart';
import 'reader_provider.dart';

/// Onglet Cassette : lecture (section 5), decodage, modification des
/// lavages, Hex Viewer et export du dump courant.
class ReaderScreen extends ConsumerWidget {
  const ReaderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final readerState = ref.watch(readerProvider);
    final isConnected = ref.watch(connectionProvider.select((s) => s.isConnected));
    final dump = readerState.currentDump;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Toolbar(dump: dump, isConnected: isConnected, isReading: readerState.isReading),
          if (readerState.isReading && dump != null) ...[
            const SizedBox(height: 8),
            const LinearProgressIndicator(),
          ],
          if (readerState.errorMessage != null) ...[
            const SizedBox(height: 16),
            ErrorBanner(
              message: readerState.errorMessage!,
              onDismiss: ref.read(readerProvider.notifier).clearError,
              action: isConnected && !readerState.isReading
                  ? TextButton(
                      onPressed: () => ref.read(readerProvider.notifier).readOnce(),
                      child: const Text('Réessayer'),
                    )
                  : null,
            ),
          ],
          const SizedBox(height: 16),
          Expanded(
            child: dump == null
                ? _EmptyState(isConnected: isConnected, isReading: readerState.isReading)
                : _DumpView(dump: dump, isConnected: isConnected),
          ),
        ],
      ),
    );
  }
}

class _Toolbar extends ConsumerWidget {
  const _Toolbar({required this.dump, required this.isConnected, required this.isReading});
  final EepromDump? dump;
  final bool isConnected;
  final bool isReading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final d = dump;
    final String subtitle;
    if (d == null) {
      subtitle = 'Aucune cassette lue pour le moment';
    } else {
      final when = DateFormat('dd/MM/yyyy à HH:mm:ss').format(d.capturedAt);
      subtitle = d.sourcePort != null
          ? 'Lue le $when sur ${d.sourcePort}'
          : 'Fichier « ${d.label ?? 'dump'} » · $when';
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      alignment: WrapAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Cassette', style: theme.textTheme.headlineSmall),
            Text(subtitle,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (d != null) ...[
              _CompareMenuButton(dump: d),
              _SaveMenuButton(dump: d),
            ],
            Tooltip(
              message: isConnected ? 'Raccourci : F5' : 'Connectez d\'abord le lecteur',
              child: PrimaryButton(
                label: d == null ? 'Lire la cassette' : 'Relire',
                icon: Icons.refresh,
                isLoading: isReading,
                onPressed:
                    isConnected ? () => ref.read(readerProvider.notifier).readOnce() : null,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _EmptyState extends ConsumerWidget {
  const _EmptyState({required this.isConnected, required this.isReading});
  final bool isConnected;
  final bool isReading;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isConnected ? Icons.inventory_2_outlined : Icons.usb_off,
              size: 64,
              color: theme.colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              isReading
                  ? 'Lecture en cours…'
                  : isConnected
                      ? 'Prêt à lire la cassette'
                      : 'Lecteur non connecté',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              isConnected
                  ? 'Insérez la cassette dans le lecteur puis lancez la lecture.'
                  : 'Connectez l\'Arduino pour lire une cassette, ou ouvrez une '
                      'lecture précédente depuis l\'historique.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            if (isReading)
              const CircularProgressIndicator()
            else if (isConnected)
              PrimaryButton(
                label: 'Lire la cassette',
                icon: Icons.download,
                onPressed: () => ref.read(readerProvider.notifier).readOnce(),
              )
            else
              Wrap(
                spacing: 8,
                children: [
                  PrimaryButton(
                    label: 'Se connecter',
                    icon: Icons.usb,
                    onPressed: () =>
                        ref.read(currentTabProvider.notifier).state = AppTab.connection,
                  ),
                  OutlinedButton.icon(
                    onPressed: () =>
                        ref.read(currentTabProvider.notifier).state = AppTab.history,
                    icon: const Icon(Icons.history),
                    label: const Text('Historique'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _DumpView extends ConsumerWidget {
  const _DumpView({required this.dump, required this.isConnected});
  final EepromDump dump;
  final bool isConnected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decoder = ref.watch(decoderServiceProvider);
    final info = decoder.decode(dump);
    final regions = cassetteHexRegions(decoder, info);

    final summary = [
      DecoderInfoCard(info: info),
      const SizedBox(height: 16),
      WashCountEditor(info: info, isConnected: isConnected),
    ];

    Widget hexCard({required bool expand}) => SectionCard(
          title: 'Données brutes',
          subtitle: '${dump.length} octets · survolez un octet pour le détail',
          icon: Icons.grid_view,
          expandChild: expand,
          child: expand
              ? HexViewerWidget(bytes: dump.bytes, regions: regions)
              : SizedBox(
                  height: 520,
                  child: HexViewerWidget(bytes: dump.bytes, regions: regions),
                ),
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth >= 1100) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: summary,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(child: hexCard(expand: true)),
            ],
          );
        }
        return ListView(
          children: [
            ...summary,
            const SizedBox(height: 16),
            hexCard(expand: false),
          ],
        );
      },
    );
  }
}

class _CompareMenuButton extends ConsumerWidget {
  const _CompareMenuButton({required this.dump});
  final EepromDump dump;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void use(bool asA) {
      final notifier = ref.read(compareProvider.notifier);
      asA ? notifier.setDumpA(dump) : notifier.setDumpB(dump);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Dump défini comme ${asA ? 'A (avant)' : 'B (après)'}.'),
          action: SnackBarAction(
            label: 'Ouvrir la comparaison',
            onPressed: () => ref.read(currentTabProvider.notifier).state = AppTab.compare,
          ),
        ),
      );
    }

    return MenuAnchor(
      builder: (context, controller, child) => OutlinedButton.icon(
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
        icon: const Icon(Icons.compare_arrows),
        label: const Text('Comparer'),
      ),
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Text('A'),
          onPressed: () => use(true),
          child: const Text('Utiliser comme dump A (avant)'),
        ),
        MenuItemButton(
          leadingIcon: const Text('B'),
          onPressed: () => use(false),
          child: const Text('Utiliser comme dump B (après)'),
        ),
      ],
    );
  }
}

class _SaveMenuButton extends ConsumerWidget {
  const _SaveMenuButton({required this.dump});
  final EepromDump dump;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MenuAnchor(
      builder: (context, controller, child) => OutlinedButton.icon(
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
        icon: const Icon(Icons.save_outlined),
        label: const Text('Exporter'),
      ),
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(Icons.description_outlined),
          onPressed: () => _saveAs(context, ref, 'bin'),
          child: const Text('Binaire brut (.bin)'),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.notes),
          onPressed: () => _saveAs(context, ref, 'hex'),
          child: const Text('Texte hexadécimal (.hex)'),
        ),
        MenuItemButton(
          leadingIcon: const Icon(Icons.data_object),
          onPressed: () => _saveAs(context, ref, 'json'),
          child: const Text('JSON avec métadonnées (.json)'),
        ),
      ],
    );
  }

  Future<void> _saveAs(BuildContext context, WidgetRef ref, String format) async {
    final location = await getSaveLocation(
      suggestedName: dump.suggestedFileName(format),
      acceptedTypeGroups: [
        XTypeGroup(label: format.toUpperCase(), extensions: [format]),
      ],
    );
    if (location == null) return;
    await ref.read(dumpStorageProvider).saveAs(dump, location.path, format: format);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Dump enregistré : ${location.path}')),
      );
    }
  }
}
