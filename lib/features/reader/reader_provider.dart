import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/eeprom_dump.dart';
import '../../core/providers.dart';
import '../../core/serial/serial_service.dart';

/// Etat du module Lecture (section 5) : dernier dump lu, chargement,
/// erreur.
class ReaderState {
  const ReaderState({this.currentDump, this.isReading = false, this.errorMessage});

  final EepromDump? currentDump;
  final bool isReading;
  final String? errorMessage;

  ReaderState copyWith({
    EepromDump? currentDump,
    bool? isReading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ReaderState(
      currentDump: currentDump ?? this.currentDump,
      isReading: isReading ?? this.isReading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class ReaderNotifier extends StateNotifier<ReaderState> {
  ReaderNotifier(this._ref) : super(const ReaderState());

  final Ref _ref;

  /// Envoie la commande, recoit les 256 octets, verifie la taille et
  /// cree l'objet memoire (section 5, module Lecture), puis declenche la
  /// sauvegarde automatique (section 6).
  Future<void> readOnce({bool autoSave = true}) async {
    state = state.copyWith(isReading: true, clearError: true);
    try {
      final protocol = _ref.read(eepromProtocolProvider);
      final dump = await protocol.readEeprom();
      state = state.copyWith(currentDump: dump, isReading: false);
      if (autoSave) {
        await _ref.read(dumpStorageProvider).autoSave(dump);
      }
    } on SerialException catch (e) {
      state = state.copyWith(isReading: false, errorMessage: e.message);
    }
  }

  void clear() {
    state = const ReaderState();
  }

  /// Charge un dump deja existant (depuis l'historique ou un fichier) sans
  /// repasser par le port serie.
  void loadExisting(EepromDump dump) {
    state = state.copyWith(currentDump: dump, clearError: true);
  }
}

final readerProvider = StateNotifierProvider<ReaderNotifier, ReaderState>((ref) {
  return ReaderNotifier(ref);
});
