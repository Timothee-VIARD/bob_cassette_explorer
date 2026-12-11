import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/buttons/primary_button.dart';
import '../../shared/cards/section_card.dart';
import '../../shared/dialogs/error_banner.dart';
import '../home/navigation_provider.dart';
import '../reader/reader_provider.dart';
import 'connection_provider.dart';

/// Module Connexion (section 5).
///
/// Apres une connexion reussie, l'application bascule automatiquement sur
/// l'onglet Cassette et lance une premiere lecture : l'utilisateur n'a
/// qu'un seul bouton a presser pour voir sa cassette.
class ConnectionScreen extends ConsumerWidget {
  const ConnectionScreen({super.key});

  Future<void> _connectAndRead(WidgetRef ref) async {
    final ok = await ref.read(connectionProvider.notifier).connect();
    if (!ok) return;
    ref.read(currentTabProvider.notifier).state = AppTab.cassette;
    await ref.read(readerProvider.notifier).readOnce();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(connectionProvider);
    final notifier = ref.read(connectionProvider.notifier);
    final theme = Theme.of(context);

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Text('Connecter le lecteur', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'Branchez l\'Arduino en USB, insérez la cassette dans le lecteur, '
              'puis cliquez sur « Connecter et lire ».',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            SectionCard(
              title: 'Port série',
              icon: Icons.usb,
              trailing: _StatusChip(
                isConnected: state.isConnected,
                isConnecting: state.isConnecting,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: state.availablePorts.isEmpty
                            ? const _NoPortHint()
                            : DropdownButtonFormField<String>(
                                key: ValueKey(
                                    '${state.selectedPort}|${state.availablePorts.join(',')}'),
                                initialValue: state.selectedPort,
                                decoration: const InputDecoration(labelText: 'Port'),
                                items: [
                                  for (final port in state.availablePorts)
                                    DropdownMenuItem(
                                      value: port,
                                      child: _PortLabel(
                                        port: port,
                                        description: state.portDescriptions[port],
                                        isArduino: port == state.autoDetectedPort,
                                      ),
                                    ),
                                ],
                                onChanged: (state.isConnected || state.isConnecting)
                                    ? null
                                    : (value) {
                                        if (value != null) notifier.selectPort(value);
                                      },
                              ),
                      ),
                      const SizedBox(width: 12),
                      Tooltip(
                        message: 'Rechercher à nouveau les ports',
                        child: OutlinedButton.icon(
                          onPressed: (state.isConnected || state.isConnecting)
                              ? null
                              : notifier.refreshPorts,
                          icon: const Icon(Icons.refresh),
                          label: const Text('Rafraîchir'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (!state.isConnected)
                        PrimaryButton(
                          label: 'Connecter et lire',
                          icon: Icons.link,
                          isLoading: state.isConnecting,
                          onPressed:
                              state.selectedPort == null ? null : () => _connectAndRead(ref),
                        )
                      else ...[
                        PrimaryButton(
                          label: 'Voir la cassette',
                          icon: Icons.inventory_2,
                          onPressed: () =>
                              ref.read(currentTabProvider.notifier).state = AppTab.cassette,
                        ),
                        OutlinedButton.icon(
                          onPressed: notifier.disconnect,
                          icon: const Icon(Icons.link_off),
                          label: const Text('Déconnecter'),
                        ),
                      ],
                      if (state.isConnecting)
                        Text(
                          'Patientez, l\'Arduino redémarre…',
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                  if (state.firmwareVersion != null) ...[
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Icon(Icons.memory, size: 16, color: theme.colorScheme.onSurfaceVariant),
                        const SizedBox(width: 6),
                        Text('Firmware ${state.firmwareVersion}',
                            style: theme.textTheme.bodySmall),
                      ],
                    ),
                  ],
                  if (state.firmwareOutdated) ...[
                    const SizedBox(height: 12),
                    const ErrorBanner(
                      severity: BannerSeverity.warning,
                      message: 'Firmware obsolète : reflashez la carte avec le '
                          'firmware.ino fourni, sinon les lectures échoueront.',
                    ),
                  ],
                  if (state.errorMessage != null) ...[
                    const SizedBox(height: 16),
                    ErrorBanner(
                      message: state.errorMessage!,
                      onDismiss: notifier.clearError,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
            const _HelpCard(),
          ],
        ),
      ),
    );
  }
}

class _PortLabel extends StatelessWidget {
  const _PortLabel({required this.port, required this.description, required this.isArduino});
  final String port;
  final String? description;
  final bool isArduino;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(port, style: const TextStyle(fontWeight: FontWeight.w600)),
        if (description != null) ...[
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              description!,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
        if (isArduino) ...[
          const SizedBox(width: 8),
          Icon(Icons.auto_awesome, size: 14, color: theme.colorScheme.primary),
        ],
      ],
    );
  }
}

class _NoPortHint extends StatelessWidget {
  const _NoPortHint();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(Icons.usb_off, color: theme.colorScheme.onSurfaceVariant),
        const SizedBox(width: 8),
        const Expanded(
          child: Text('Aucun port détecté. Branchez l\'Arduino puis cliquez sur Rafraîchir.'),
        ),
      ],
    );
  }
}

class _HelpCard extends StatelessWidget {
  const _HelpCard();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return SectionCard(
      title: 'En cas de problème',
      icon: Icons.help_outline,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('• Le port de l\'Arduino est marqué d\'une ✦ quand il est reconnu.', style: muted),
          const SizedBox(height: 4),
          Text('• Fermez l\'IDE Arduino ou tout moniteur série qui utiliserait le port.',
              style: muted),
          const SizedBox(height: 4),
          Text('• Erreur de synchronisation : reflashez le firmware fourni dans '
              'arduino/firmware.', style: muted),
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.isConnected, required this.isConnecting});
  final bool isConnected;
  final bool isConnecting;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isConnecting
        ? Colors.orange
        : isConnected
            ? Colors.green
            : theme.colorScheme.outline;
    final label = isConnecting ? 'Connexion…' : (isConnected ? 'Connecté' : 'Déconnecté');
    return Chip(
      visualDensity: VisualDensity.compact,
      avatar: Icon(Icons.circle, size: 10, color: color),
      label: Text(label),
    );
  }
}
