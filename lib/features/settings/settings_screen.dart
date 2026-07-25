import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/app.dart';
import '../../shared/cards/section_card.dart';

/// Module Paramètres (section 5) : theme et informations sur
/// l'application. Point d'extension pour les futures options (section 6 :
/// support multi-EEPROM, plugins de décodage...).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(themeModeProvider);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        SectionCard(
          title: 'Apparence',
          icon: Icons.palette_outlined,
          child: SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.light, label: Text('Clair'), icon: Icon(Icons.light_mode)),
              ButtonSegment(value: ThemeMode.dark, label: Text('Sombre'), icon: Icon(Icons.dark_mode)),
              ButtonSegment(value: ThemeMode.system, label: Text('Système'), icon: Icon(Icons.settings_suggest)),
            ],
            selected: {mode},
            onSelectionChanged: (selection) =>
                ref.read(themeModeProvider.notifier).state = selection.first,
          ),
        ),
        const SizedBox(height: 16),
        SectionCard(
          title: 'À propos',
          icon: Icons.info_outline,
          child: const Text(
            'Bob Cassette Explorer v1.0\n'
            'Application Flutter Desktop pour la lecture, la sauvegarde et '
            'l\'analyse de cassettes Bob via EEPROM I²C 24C02.\n\n'
            'Aucune écriture EEPROM n\'est réalisée dans cette version.',
          ),
        ),
      ],
    );
  }
}
