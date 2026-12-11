import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';

enum BannerSeverity { error, warning, success, info }

/// Bandeau de message reutilisable (section 8, "gestion centralisee des
/// erreurs"). Par defaut un bandeau d'erreur ; [severity] permet aussi
/// d'afficher un avertissement, un succes ou une information.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner({
    super.key,
    required this.message,
    this.onDismiss,
    this.severity = BannerSeverity.error,
    this.action,
  });

  final String message;
  final VoidCallback? onDismiss;
  final BannerSeverity severity;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (Color bg, Color fg, IconData icon) = switch (severity) {
      BannerSeverity.error => (scheme.errorContainer, scheme.onErrorContainer, Icons.error_outline),
      BannerSeverity.warning => (
          Colors.orange.withValues(alpha: 0.18),
          scheme.onSurface,
          Icons.warning_amber_rounded
        ),
      BannerSeverity.success => (
          AppTheme.successColor.withValues(alpha: 0.16),
          scheme.onSurface,
          Icons.check_circle_outline
        ),
      BannerSeverity.info => (
          scheme.secondaryContainer,
          scheme.onSecondaryContainer,
          Icons.info_outline
        ),
    };
    final iconColor = switch (severity) {
      BannerSeverity.warning => Colors.orange.shade800,
      BannerSeverity.success => AppTheme.successColor,
      _ => fg,
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: TextStyle(color: fg))),
          if (action != null) ...[const SizedBox(width: 8), action!],
          if (onDismiss != null)
            IconButton(
              tooltip: 'Masquer',
              visualDensity: VisualDensity.compact,
              icon: Icon(Icons.close, color: fg, size: 18),
              onPressed: onDismiss,
            ),
        ],
      ),
    );
  }
}

/// Boite de dialogue de confirmation generique (ex. suppression d'un
/// element de l'historique).
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Confirmer',
  bool destructive = false,
  IconData? icon,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) {
      final scheme = Theme.of(context).colorScheme;
      return AlertDialog(
        icon: icon == null ? null : Icon(icon),
        title: Text(title),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Text(message),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            style: destructive
                ? FilledButton.styleFrom(
                    backgroundColor: scheme.error, foregroundColor: scheme.onError)
                : null,
            autofocus: true,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(confirmLabel),
          ),
        ],
      );
    },
  );
  return result ?? false;
}
