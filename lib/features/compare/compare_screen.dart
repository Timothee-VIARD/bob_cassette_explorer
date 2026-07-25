import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../hex_viewer/hex_viewer_widget.dart';
import '../../shared/buttons/primary_button.dart';
import '../../shared/cards/section_card.dart';
import 'compare_provider.dart';

/// Module Comparaison (section 5) :
///   Dump A / Dump B -> Comparer -> tableau des différences colorées.
class CompareScreen extends ConsumerWidget {
  const CompareScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(compareProvider);
    final notifier = ref.read(compareProvider.notifier);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: SectionCard(
                  title: 'Dump A',
                  child: _DumpSlot(
                    length: state.dumpA?.length,
                    onPick: () async {
                      final dump = await _pickDump(ref);
                      if (dump != null) notifier.setDumpA(dump);
                    },
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: SectionCard(
                  title: 'Dump B',
                  child: _DumpSlot(
                    length: state.dumpB?.length,
                    onPick: () async {
                      final dump = await _pickDump(ref);
                      if (dump != null) notifier.setDumpB(dump);
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              PrimaryButton(
                label: 'Comparer',
                icon: Icons.compare_arrows,
                onPressed: (state.dumpA != null && state.dumpB != null)
                    ? notifier.compare
                    : null,
              ),
              const SizedBox(width: 16),
              if (state.result != null)
                Text(
                  state.result!.areIdentical
                      ? 'Les deux dumps sont identiques.'
                      : '${state.result!.differenceCount} différence(s) détectée(s).',
                ),
            ],
          ),
          const SizedBox(height: 24),
          if (state.result != null && !state.result!.areIdentical)
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 2,
                    child: SectionCard(
                      title: 'Vue hexadécimale — différences surlignées',
                      child: SizedBox(
                        height: 420,
                        child: HexViewerWidget(
                          bytes: state.dumpB!.bytes,
                          highlightedOffsets:
                              state.result!.differences.map((d) => d.address).toSet(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 1,
                    child: SectionCard(
                      title: 'Adresse / Avant / Après',
                      child: SizedBox(
                        height: 420,
                        child: ListView.builder(
                          itemCount: state.result!.differences.length,
                          itemBuilder: (context, index) {
                            final diff = state.result!.differences[index];
                            return ListTile(
                              dense: true,
                              title: Text(diff.addressHex,
                                  style: const TextStyle(fontFamily: 'monospace')),
                              trailing: Text(
                                '${diff.beforeHex} → ${diff.afterHex}',
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  color: Theme.of(context).colorScheme.error,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<dynamic> _pickDump(WidgetRef ref) async {
    final file = await openFile(acceptedTypeGroups: [
      const XTypeGroup(label: 'Dump EEPROM', extensions: ['bin', 'hex', 'json']),
    ]);
    if (file == null) return null;
    return ref.read(dumpStorageProvider).loadFrom(file.path);
  }
}

class _DumpSlot extends StatelessWidget {
  const _DumpSlot({required this.length, required this.onPick});
  final int? length;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(length == null ? 'Aucun dump sélectionné' : '$length octets chargés'),
        ),
        OutlinedButton(onPressed: onPick, child: const Text('Choisir…')),
      ],
    );
  }
}
