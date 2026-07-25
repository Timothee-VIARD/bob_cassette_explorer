import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../reader/reader_provider.dart';
import '../../shared/dialogs/error_banner.dart';
import 'history_provider.dart';

/// Module Historique (section 5) : liste des lectures, double-clic pour
/// ouvrir le dump correspondant.
class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(historyProvider);
    final dateFormat = DateFormat('dd/MM/yyyy HH:mm:ss');

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text('Historique des lectures', style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              IconButton(
                icon: const Icon(Icons.refresh),
                onPressed: () => ref.read(historyProvider.notifier).refresh(),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: historyAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => ErrorBanner(message: 'Erreur historique : $e'),
              data: (files) {
                if (files.isEmpty) {
                  return const Center(child: Text('Aucune lecture enregistrée.'));
                }
                return ListView.separated(
                  itemCount: files.length,
                  separatorBuilder: (_, __) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final file = files[index];
                    final modified = file.statSync().modified;
                    return ListTile(
                      leading: const Icon(Icons.memory),
                      title: Text(file.uri.pathSegments.last),
                      subtitle: Text(dateFormat.format(modified)),
                      onTap: () async {
                        final dump = await ref.read(historyProvider.notifier).open(file);
                        ref.read(readerProvider.notifier).loadExisting(dump);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Dump chargé dans le lecteur.')),
                          );
                        }
                      },
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => ref.read(historyProvider.notifier).delete(file),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
