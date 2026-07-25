import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/cards/section_card.dart';
import '../../shared/dialogs/error_banner.dart';
import '../reader/reader_provider.dart';
import 'bob_cassette_info.dart';

/// Module Ecriture (section 9, etape 10) : permet de modifier le nombre de
/// lavages restants, borne selon la capacite physique du reservoir de la
/// cassette (30 pour une "Classique", 1 pour une "Rock'n'roll").
class WashCountEditor extends ConsumerStatefulWidget {
  const WashCountEditor({super.key, required this.info, required this.isConnected});

  final BobCassetteInfo info;
  final bool isConnected;

  @override
  ConsumerState<WashCountEditor> createState() => _WashCountEditorState();
}

class _WashCountEditorState extends ConsumerState<WashCountEditor> {
  late int _draftValue;

  @override
  void initState() {
    super.initState();
    _draftValue = widget.info.washCount;
  }

  @override
  void didUpdateWidget(covariant WashCountEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Resynchronise le curseur si un nouveau dump a ete lu entre-temps.
    if (oldWidget.info.washCount != widget.info.washCount ||
        oldWidget.info.cassetteType != widget.info.cassetteType) {
      _draftValue = widget.info.washCount.clamp(
        widget.info.cassetteType.washBounds.min,
        widget.info.cassetteType.washBounds.max,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bounds = widget.info.cassetteType.washBounds;
    final readerState = ref.watch(readerProvider);
    final canWrite = widget.isConnected && !readerState.isWriting && !readerState.isReading;

    return SectionCard(
      title: 'Modifier les lavages restants',
      icon: Icons.edit_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Cassette "${widget.info.cassetteType.label}" — plage autorisée : '
            '${bounds.min} à ${bounds.max} lavages.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Slider(
                  value: _draftValue.toDouble(),
                  min: bounds.min.toDouble(),
                  max: bounds.max.toDouble(),
                  divisions: (bounds.max - bounds.min) == 0 ? null : (bounds.max - bounds.min),
                  label: '$_draftValue',
                  onChanged: canWrite
                      ? (value) => setState(() => _draftValue = value.round())
                      : null,
                ),
              ),
              SizedBox(
                width: 56,
                child: Text(
                  '$_draftValue',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              FilledButton.icon(
                onPressed: (canWrite && _draftValue != widget.info.washCount)
                    ? () => _confirmAndWrite(context)
                    : null,
                icon: readerState.isWriting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save),
                label: const Text('Écrire sur la cassette'),
              ),
              const SizedBox(width: 12),
              if (!widget.isConnected)
                const Expanded(
                  child: Text('Connectez-vous à l\'Arduino pour écrire.'),
                ),
              if (readerState.lastWriteSucceeded) ...[
                const Icon(Icons.check_circle, color: Colors.green, size: 18),
                const SizedBox(width: 4),
                const Text('Écriture vérifiée avec succès.'),
              ],
            ],
          ),
          if (readerState.errorMessage != null) ...[
            const SizedBox(height: 12),
            ErrorBanner(message: readerState.errorMessage!),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmAndWrite(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer l\'écriture EEPROM'),
        content: Text(
          'Vous allez remplacer la valeur actuelle '
          '(${widget.info.washCount} lavages restants) par $_draftValue sur '
          'la cassette physique. Cette action est réelle et immédiate.\n\n'
          'Le dump actuel a déjà été sauvegardé automatiquement dans '
          'l\'historique avant toute écriture, vous pourrez donc comparer '
          'avant/après ou revenir en arrière manuellement si besoin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Écrire'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(readerProvider.notifier).writeWashCount(_draftValue);
    }
  }
}
