import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/eeprom_dump.dart';
import '../../core/providers.dart';

/// Module Historique (section 5) : liste des lectures passees, avec
/// ouverture au double-clic.
class HistoryNotifier extends StateNotifier<AsyncValue<List<File>>> {
  HistoryNotifier(this._ref) : super(const AsyncValue.loading()) {
    refresh();
  }

  final Ref _ref;

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    try {
      final files = await _ref.read(dumpStorageProvider).listHistory();
      state = AsyncValue.data(files);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<EepromDump> open(File file) {
    return _ref.read(dumpStorageProvider).loadFrom(file.path);
  }

  Future<void> delete(File file) async {
    await _ref.read(dumpStorageProvider).deleteHistoryEntry(file);
    await refresh();
  }
}

final historyProvider =
    StateNotifierProvider<HistoryNotifier, AsyncValue<List<File>>>((ref) {
  return HistoryNotifier(ref);
});
