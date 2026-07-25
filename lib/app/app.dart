import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../features/home/home_screen.dart';
import 'theme/app_theme.dart';

/// Mode de theme choisi dans le module Paramètres.
final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

class BobCassetteExplorerApp extends ConsumerWidget {
  const BobCassetteExplorerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    return MaterialApp(
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: themeMode,
      home: const HomeScreen(),
    );
  }
}
