import 'package:flutter/material.dart';

/// Theme Material 3 centralise (section 8, "Material 3").
class AppTheme {
  AppTheme._();

  static const Color seed = Color(0xFF3D5AFE);

  /// Police a chasse fixe. Sous Windows, la famille generique
  /// "monospace" n'est pas resolue par Flutter : on cible donc Consolas
  /// explicitement, avec des replis pour les autres plateformes.
  static const String monoFamily = 'Consolas';
  static const List<String> monoFallback = [
    'Cascadia Mono',
    'Courier New',
    'Menlo',
    'monospace',
  ];

  static TextStyle mono(TextStyle? base) => (base ?? const TextStyle()).copyWith(
        fontFamily: monoFamily,
        fontFamilyFallback: monoFallback,
        fontFeatures: const [FontFeature.tabularFigures()],
      );

  /// Couleurs d'accent par type de cassette (Pop / Rock'n'roll).
  static const Color popColor = Color(0xFF2E7DFF);
  static const Color rockColor = Color(0xFFE0457B);
  static const Color successColor = Color(0xFF2E9E5B);

  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final scheme = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      visualDensity: VisualDensity.standard,
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: scheme.surfaceContainerLow,
        indicatorColor: scheme.primaryContainer,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: scheme.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surfaceContainerLow,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      tooltipTheme: const TooltipThemeData(waitDuration: Duration(milliseconds: 400)),
      inputDecorationTheme: const InputDecorationTheme(
        border: OutlineInputBorder(),
        isDense: true,
      ),
    );
  }
}
