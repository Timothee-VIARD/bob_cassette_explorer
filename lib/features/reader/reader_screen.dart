import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../compare/compare_provider.dart';
import '../connection/connection_provider.dart';
import '../decoder/decoder_info_card.dart';
import '../decoder/wash_count_editor.dart';
import '../hex_viewer/hex_viewer_widget.dart';
import '../../shared/buttons/primary_button.dart';
import '../../shared/cards/section_card.dart';
import '../../shared/dialogs/error_banner.dart';
import 'reader_provider.dart';

/// Module Lecture (section 5) + integration Hex Viewer / Decodage /
/// Sauvegarde pour visualiser et exporter le dump courant.
class ReaderScreen extends ConsumerWidget {
  const ReaderScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final readerState = ref.watch(readerProvider);
    final connectionState = ref.watch(connectionProvider);
    final dump = readerState.currentDump;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              PrimaryButton(
                label: 'Lire l\'EEPROM',
                icon: Icons.download,
                isLoading: readerState.isReading,
                onPressed: connectionState.isConnected
                    ? () => ref.read(readerProvider.notifier).readOnce()
                    : null,
              ),
              const SizedBox(width: 16),
              if (!connectionState.isConnected)
                const Text('Connectez-vous à l\'Arduino pour lire l\'EEPROM.'),
              const Spacer(),
              if (dump != null) ...[
                OutlinedButton.icon(
                  icon: const Icon(Icons.compare_arrows),
                  label: const Text('Définir comme dump A'),
                  onPressed: () => ref.read(compareProvider.notifier).setDumpA(dump),
                ),
                const SizedBox(width: 8),
                OutlinedButton.icon(
                  icon: const Icon(Icons.compare_arrows),
                  label: const Text('Définir comme dump B'),
                  onPressed: () => ref.read(compareProvider.notifier).setDumpB(dump),
                ),
                const SizedBox(width: 8),
                _SaveMenuButton(),
              ],
            ],
          ),
          if (readerState.errorMessage != null) ...[
            const SizedBox(height: 16),
            ErrorBanner(message: readerState.errorMessage!),
          ],
          const SizedBox(height: 24),
          if (dump == null)
            const Expanded(
              child: Center(
                child: Text('Aucun dump chargé pour le moment.'),
              ),
            )
          else
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: SectionCard(
                      title: 'Hex Viewer — ${dump.length} octets',
                      icon: Icons.grid_view,
                      child: SizedBox(
                        height: 480,
                        child: HexViewerWidget(bytes: dump.bytes),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 1,
                    child: Consumer(
                      builder: (context, ref, _) {
                        final decoder = ref.read(decoderServiceProvider);
                        final info = decoder.decode(dump);
                        return SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              DecoderInfoCard(info: info),
                              const SizedBox(height: 16),
                              WashCountEditor(
                                info: info,
                                isConnected: connectionState.isConnected,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SaveMenuButton extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dump = ref.read(readerProvider).currentDump;
    return MenuAnchor(
      builder: (context, controller, child) {
        return FilledButton.tonalIcon(
          onPressed: dump == null
              ? null
              : () => controller.isOpen ? controller.close() : controller.open(),
          icon: const Icon(Icons.save),
          label: const Text('Sauvegarder'),
        );
      },
      menuChildren: [
        MenuItemButton(
          child: const Text('Format .bin'),
          onPressed: () => _saveAs(context, ref, 'bin'),
        ),
        MenuItemButton(
          child: const Text('Format .hex'),
          onPressed: () => _saveAs(context, ref, 'hex'),
        ),
        MenuItemButton(
          child: const Text('Format .json'),
          onPressed: () => _saveAs(context, ref, 'json'),
        ),
      ],
    );
  }

  Future<void> _saveAs(BuildContext context, WidgetRef ref, String format) async {
    final dump = ref.read(readerProvider).currentDump;
    if (dump == null) return;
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
