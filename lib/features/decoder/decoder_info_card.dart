import 'package:flutter/material.dart';

import '../../shared/cards/section_card.dart';
import 'bob_cassette_info.dart';

/// Module Decodage (section 5) :
///   UUID              4118d28f...
///   Type              Classique
///   Lavages           0
///   Adresse EEPROM    0x50
class DecoderInfoCard extends StatelessWidget {
  const DecoderInfoCard({super.key, required this.info});

  final BobCassetteInfo info;

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Décodage cassette Bob',
      icon: Icons.memory,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _InfoRow(label: 'UUID', value: info.uuid.isEmpty ? '—' : info.uuid),
          _InfoRow(label: 'Type', value: info.cassetteType.label),
          _InfoRow(label: 'Lavages restants', value: '${info.washCount}'),
          _InfoRow(label: 'Adresse EEPROM', value: info.eepromAddressHex),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 140,
            child: Text(label, style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            )),
          ),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFamily: 'monospace',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
