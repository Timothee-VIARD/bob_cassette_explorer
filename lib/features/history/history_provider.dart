import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/eeprom_dump.dart';
import '../../core/providers.dart';

/// Une lecture enregistree dans l'historique. Le dump est charge d'avance
/// (256 octets par fichier) pour pouvoir afficher directement le type de
/// cassette et le nombre de lavages dans la liste.
class HistoryEntry {
  const HistoryEntry({required this.file, required this.modified, this.dump});

  final File file;
  final DateTime modified;

  /// `null` si le fichier n'a pas pu etre relu.
  final EepromDump? dump;

  String get fileName => file.uri.pathSegments.last;
}

/// Module Historique (section 5) : liste des lectures passees.
class HistoryNotifier extends StateNotifier<AsyncValue<List<HistoryEntry>>> {
  HistoryNotifier(this._ref) : super(const AsyncValue.loading()) {
    refresh();
  }

  final Ref _ref;

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    try {
      final storage = _ref.read(dumpStorageProvider);
      final files = await storage.listHistory();
      final entries = <HistoryEntry>[];
      for (final file in files) {
        EepromDump? dump;
        try {
          dump = await storage.loadFrom(file.path);
        } catch (_) {
          dump = null;
        }
        entries.add(HistoryEntry(
          file: file,
          modified: await file.lastModified(),
          dump: dump,
        ));
      }
      state = AsyncValue.data(entries);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<EepromDump> open(HistoryEntry entry) async {
    return entry.dump ?? await _ref.read(dumpStorageProvider).loadFrom(entry.file.path);
  }

  Future<void> delete(HistoryEntry entry) async {
    await _ref.read(dumpStorageProvider).deleteHistoryEntry(entry.file);
    await refresh();
  }
}

final historyProvider =
    StateNotifierProvider<HistoryNotifier, AsyncValue<List<HistoryEntry>>>((ref) {
  return HistoryNotifier(ref);
});
