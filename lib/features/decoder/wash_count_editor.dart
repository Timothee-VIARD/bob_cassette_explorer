import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/cards/section_card.dart';
import '../../shared/dialogs/error_banner.dart';
import '../reader/reader_provider.dart';
import 'bob_cassette_info.dart';
import 'cassette_style.dart';

/// Module Ecriture (section 9, etape 10) : permet de modifier le nombre de
/// lavages restants, borne selon la capacite physique du reservoir de la
/// cassette (30 pour une "Pop", 1 pour une "Rock'n'roll").
class WashCountEditor extends ConsumerStatefulWidget {
  const WashCountEditor({super.key, required this.info, required this.isConnected});

  final BobCassetteInfo info;
  final bool isConnected;

  @override
  ConsumerState<WashCountEditor> createState() => _WashCountEditorState();
}

class _WashCountEditorState extends ConsumerState<WashCountEditor> {
  late int _draftValue;

  WashBounds get _bounds => widget.info.cassetteType.washBounds;

  @override
  void initState() {
    super.initState();
    _draftValue = _bounds.clamp(widget.info.washCount);
  }

  @override
  void didUpdateWidget(covariant WashCountEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Resynchronise la valeur si un nouveau dump a ete lu entre-temps.
    if (oldWidget.info.washCount != widget.info.washCount ||
        oldWidget.info.cassetteType != widget.info.cassetteType) {
      _draftValue = _bounds.clamp(widget.info.washCount);
    }
  }

  void _set(int value) => setState(() => _draftValue = _bounds.clamp(value));

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bounds = _bounds;
    final readerState = ref.watch(readerProvider);
    final busy = readerState.isWriting || readerState.isReading;
    final canEdit = widget.isConnected && !busy && bounds.isEditable;
    final changed = _draftValue != widget.info.washCount;
    final accent = widget.info.cassetteType.color(theme.colorScheme);

    return SectionCard(
      title: 'Modifier les lavages restants',
      icon: Icons.edit_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!bounds.isEditable)
            const ErrorBanner(
              severity: BannerSeverity.info,
              message: 'Type de cassette non reconnu : la modification est '
                  'désactivée par sécurité.',
            )
          else ...[
            Row(
              children: [
                IconButton.filledTonal(
                  tooltip: 'Un lavage de moins',
                  onPressed: canEdit && _draftValue > bounds.min
                      ? () => _set(_draftValue - 1)
                      : null,
                  icon: const Icon(Icons.remove),
                ),
                Expanded(
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      activeTrackColor: accent,
                      thumbColor: accent,
                    ),
                    child: Slider(
                      value: _draftValue.toDouble(),
                      min: bounds.min.toDouble(),
                      max: bounds.max.toDouble(),
                      divisions: bounds.max - bounds.min,
                      label: '$_draftValue',
                      onChanged: canEdit ? (value) => _set(value.round()) : null,
                    ),
                  ),
                ),
                IconButton.filledTonal(
                  tooltip: 'Un lavage de plus',
                  onPressed: canEdit && _draftValue < bounds.max
                      ? () => _set(_draftValue + 1)
                      : null,
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Center(
              child: Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: '${widget.info.washCount}',
                      style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
                    ),
                    if (changed) ...[
                      const TextSpan(text: '  →  '),
                      TextSpan(
                        text: '$_draftValue',
                        style: TextStyle(color: accent, fontWeight: FontWeight.w700),
                      ),
                    ],
                    TextSpan(
                      text: _draftValue <= 1 ? '  lavage' : '  lavages',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
                style: theme.textTheme.headlineSmall,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  avatar: const Icon(Icons.battery_full, size: 18),
                  label: Text('Recharger (${bounds.max})'),
                  onPressed: canEdit ? () => _set(bounds.max) : null,
                ),
                ActionChip(
                  avatar: const Icon(Icons.undo, size: 18),
                  label: const Text('Annuler la modification'),
                  onPressed: canEdit && changed
                      ? () => _set(widget.info.washCount)
                      : null,
                ),
              ],
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(44)),
              onPressed: (canEdit && changed) ? () => _confirmAndWrite(context) : null,
              icon: readerState.isWriting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.save_alt),
              label: Text(readerState.isWriting
                  ? 'Écriture en cours…'
                  : changed
                      ? 'Écrire $_draftValue sur la cassette'
                      : 'Écrire sur la cassette'),
            ),
            if (!widget.isConnected) ...[
              const SizedBox(height: 8),
              Text(
                'Connectez le lecteur pour modifier la cassette.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ],
          if (readerState.lastWriteSucceeded) ...[
            const SizedBox(height: 12),
            const ErrorBanner(
              severity: BannerSeverity.success,
              message: 'Écriture vérifiée : la cassette a bien été mise à jour.',
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _confirmAndWrite(BuildContext context) async {
    final confirmed = await showConfirmDialog(
      context,
      icon: Icons.save_alt,
      title: 'Écrire sur la cassette ?',
      message: 'Lavages restants : ${widget.info.washCount} → $_draftValue.\n\n'
          'L\'écriture est immédiate. Le contenu actuel est sauvegardé dans '
          'l\'historique avant et après, pour pouvoir comparer ou revenir '
          'en arrière.',
      confirmLabel: 'Écrire',
    );
    if (confirmed) {
      await ref.read(readerProvider.notifier).writeWashCount(_draftValue);
    }
  }
}
