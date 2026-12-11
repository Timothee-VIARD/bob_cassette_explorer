import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Onglets de la navigation principale.
enum AppTab {
  connection('Connexion', Icons.usb_outlined, Icons.usb),
  cassette('Cassette', Icons.inventory_2_outlined, Icons.inventory_2),
  compare('Comparaison', Icons.compare_arrows_outlined, Icons.compare_arrows),
  history('Historique', Icons.history_outlined, Icons.history),
  settings('Paramètres', Icons.settings_outlined, Icons.settings);

  const AppTab(this.label, this.icon, this.selectedIcon);

  final String label;
  final IconData icon;
  final IconData selectedIcon;
}

/// Onglet actif, modifiable depuis n'importe quel ecran (ex. apres une
/// connexion reussie on bascule automatiquement sur l'onglet Cassette).
final currentTabProvider = StateProvider<AppTab>((ref) => AppTab.connection);
