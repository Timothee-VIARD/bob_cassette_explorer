import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/buttons/primary_button.dart';
import '../../shared/cards/section_card.dart';
import '../../shared/dialogs/error_banner.dart';
import 'connection_provider.dart';

/// Module Connexion (section 5) :
///   Port [COM5 ▼] [Rafraîchir] [Connecter]
class ConnectionScreen extends ConsumerWidget {
  const ConnectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(connectionProvider);
    final notifier = ref.read(connectionProvider.notifier);

    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        SectionCard(
          title: 'Connexion Arduino',
          icon: Icons.usb,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Text('Port'),
                  const SizedBox(width: 12),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: state.selectedPort,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: state.availablePorts
                          .map((port) => DropdownMenuItem(value: port, child: Text(port)))
                          .toList(),
                      onChanged: state.isConnected
                          ? null
                          : (value) {
                              if (value != null) notifier.selectPort(value);
                            },
                    ),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: state.isConnected ? null : notifier.refreshPorts,
                    icon: const Icon(Icons.refresh),
                    label: const Text('Rafraîchir'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  if (!state.isConnected)
                    PrimaryButton(
                      label: 'Connecter',
                      icon: Icons.link,
                      isLoading: state.isConnecting,
                      onPressed: state.selectedPort == null ? null : notifier.connect,
                    )
                  else
                    OutlinedButton.icon(
                      onPressed: notifier.disconnect,
                      icon: const Icon(Icons.link_off),
                      label: const Text('Déconnecter'),
                    ),
                  const SizedBox(width: 16),
                  _StatusChip(isConnected: state.isConnected),
                ],
              ),
              if (state.firmwareVersion != null) ...[
                const SizedBox(height: 8),
                Text('Firmware : ${state.firmwareVersion}',
                    style: Theme.of(context).textTheme.bodySmall),
              ],
              if (state.firmwareOutdated) ...[
                const SizedBox(height: 12),
                const ErrorBanner(
                  message: 'Firmware obsolète : reflashez la carte avec le '
                      'firmware.ino fourni (protocole avec en-tête de trame). '
                      'Les lectures échoueront sinon avec une erreur de '
                      'synchronisation.',
                ),
              ],
              if (state.errorMessage != null) ...[
                const SizedBox(height: 16),
                ErrorBanner(message: state.errorMessage!),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.isConnected});
  final bool isConnected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = isConnected ? Colors.green : theme.colorScheme.outline;
    return Chip(
      avatar: Icon(Icons.circle, size: 10, color: color),
      label: Text(isConnected ? 'Connecté' : 'Déconnecté'),
    );
  }
}
