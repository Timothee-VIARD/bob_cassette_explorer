import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme/app_theme.dart';
import 'bob_cassette_info.dart';
import 'cassette_style.dart';

/// Carte de synthese de la cassette (module Decodage, section 5) : type,
/// lavages restants avec jauge, UUID copiable.
class DecoderInfoCard extends StatelessWidget {
  const DecoderInfoCard({super.key, required this.info});

  final BobCassetteInfo info;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final type = info.cassetteType;
    final accent = type.color(scheme);
    final bounds = type.washBounds;
    final max = bounds.max;
    final ratio = max > 0 ? (info.washCount / max).clamp(0.0, 1.0) : 0.0;
    final overMax = max > 0 && info.washCount > max;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(type.icon, color: accent, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Cassette ${type.displayName}',
                          style: theme.textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w600)),
                      Text(
                        type == CassetteType.inconnu && info.rawTypeLabel.isNotEmpty
                            ? 'Libellé lu : « ${info.rawTypeLabel} »'
                            : type.description,
                        style: theme.textTheme.bodyMedium
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '${info.washCount}',
                  style: theme.textTheme.displayMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: info.washCount == 0 ? scheme.error : accent,
                  ),
                ),
                if (max > 0)
                  Text(' / $max',
                      style: theme.textTheme.headlineSmall
                          ?.copyWith(color: scheme.onSurfaceVariant)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    info.washCount <= 1 ? 'lavage restant' : 'lavages restants',
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            if (max > 0) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 10,
                  color: info.washCount == 0 ? scheme.error : accent,
                  backgroundColor: scheme.surfaceContainerHighest,
                ),
              ),
            ],
            if (info.washCount == 0) ...[
              const SizedBox(height: 8),
              Text('Cassette vide.', style: TextStyle(color: scheme.error)),
            ],
            if (overMax) ...[
              const SizedBox(height: 8),
              Text('Valeur supérieure à la capacité normale ($max).',
                  style: TextStyle(color: Colors.orange.shade800)),
            ],
            const SizedBox(height: 20),
            const Divider(height: 1),
            const SizedBox(height: 12),
            _InfoRow(
              label: 'UUID',
              value: info.uuid.isEmpty ? '—' : info.uuid,
              copyable: info.uuid.isNotEmpty,
            ),
            _InfoRow(label: 'Adresse I²C', value: info.eepromAddressHex),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value, this.copyable = false});
  final String label;
  final String value;
  final bool copyable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            width: 96,
            child: Text(label,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          ),
          Expanded(
            child: SelectableText(
              value,
              style: AppTheme.mono(theme.textTheme.bodyMedium),
            ),
          ),
          if (copyable)
            IconButton(
              tooltip: 'Copier',
              visualDensity: VisualDensity.compact,
              iconSize: 18,
              icon: const Icon(Icons.copy),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: value));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('UUID copié.')),
                  );
                }
              },
            )
          else
            const SizedBox(height: 40),
        ],
      ),
    );
  }
}
