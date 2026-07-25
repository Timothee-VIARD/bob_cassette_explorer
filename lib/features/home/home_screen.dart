import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../compare/compare_screen.dart';
import '../connection/connection_screen.dart';
import '../history/history_screen.dart';
import '../reader/reader_screen.dart';
import '../settings/settings_screen.dart';

/// Coquille de navigation principale (Responsive Desktop, section 8).
///
/// Regroupe les modules Connexion / Lecture / Comparaison / Historique /
/// Paramètres derrière une NavigationRail, adaptee au format desktop.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  static const _destinations = [
    NavigationRailDestination(
      icon: Icon(Icons.usb_outlined),
      selectedIcon: Icon(Icons.usb),
      label: Text('Connexion'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.download_outlined),
      selectedIcon: Icon(Icons.download),
      label: Text('Lecture'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.compare_arrows_outlined),
      selectedIcon: Icon(Icons.compare_arrows),
      label: Text('Comparaison'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.history_outlined),
      selectedIcon: Icon(Icons.history),
      label: Text('Historique'),
    ),
    NavigationRailDestination(
      icon: Icon(Icons.settings_outlined),
      selectedIcon: Icon(Icons.settings),
      label: Text('Paramètres'),
    ),
  ];

  static const _screens = [
    ConnectionScreen(),
    ReaderScreen(),
    CompareScreen(),
    HistoryScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(AppConstants.appName)),
      body: Row(
        children: [
          NavigationRail(
            selectedIndex: _selectedIndex,
            onDestinationSelected: (index) => setState(() => _selectedIndex = index),
            labelType: NavigationRailLabelType.all,
            destinations: _destinations,
          ),
          const VerticalDivider(width: 1),
          Expanded(child: _screens[_selectedIndex]),
        ],
      ),
    );
  }
}
