import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/eeprom_dump.dart';
import '../../core/providers.dart';
import '../../core/serial/serial_service.dart';
import '../history/history_provider.dart';

/// Etat du module Lecture (section 5) + Ecriture (section 9, etape 10) :
/// dernier dump lu, chargement/ecriture en cours, erreur, confirmation.
class ReaderState {
  const ReaderState({
    this.currentDump,
    this.isReading = false,
    this.isWriting = false,
    this.errorMessage,
    this.lastWriteSucceeded = false,
  });

  final EepromDump? currentDump;
  final bool isReading;
  final bool isWriting;
  final String? errorMessage;
  final bool lastWriteSucceeded;

  ReaderState copyWith({
    EepromDump? currentDump,
    bool? isReading,
    bool? isWriting,
    String? errorMessage,
    bool clearError = false,
    bool? lastWriteSucceeded,
  }) {
    return ReaderState(
      currentDump: currentDump ?? this.currentDump,
      isReading: isReading ?? this.isReading,
      isWriting: isWriting ?? this.isWriting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      lastWriteSucceeded: lastWriteSucceeded ?? this.lastWriteSucceeded,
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
    state = state.copyWith(isReading: true, clearError: true, lastWriteSucceeded: false);
    try {
      final protocol = _ref.read(eepromProtocolProvider);
      final dump = await protocol.readEeprom();
      state = state.copyWith(currentDump: dump, isReading: false);
      if (autoSave) {
        await _ref.read(dumpStorageProvider).autoSave(dump);
        _ref.read(historyProvider.notifier).refresh();
      }
    } on SerialException catch (e) {
      state = state.copyWith(isReading: false, errorMessage: e.message);
    } catch (e) {
      state = state.copyWith(isReading: false, errorMessage: 'Erreur inattendue : $e');
    }
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  void clear() {
    state = const ReaderState();
  }

  /// Charge un dump deja existant (depuis l'historique ou un fichier) sans
  /// repasser par le port serie.
  void loadExisting(EepromDump dump) {
    state = state.copyWith(currentDump: dump, clearError: true);
  }

  /// Ecrit une nouvelle valeur de "lavages restants" sur la cassette
  /// (etape 10, module Ecriture). La valeur est bornee selon le type de
  /// cassette detecte (capacite physique du reservoir), verifiee apres
  /// ecriture, et le dump avant/apres est sauvegarde automatiquement pour
  /// garder une trace comparable dans l'historique.
  Future<void> writeWashCount(int desiredValue) async {
    final dump = state.currentDump;
    if (dump == null) {
      state = state.copyWith(errorMessage: 'Aucun dump chargé : lisez la cassette avant d\'écrire.');
      return;
    }

    final decoder = _ref.read(decoderServiceProvider);
    final offsets = decoder.offsets;
    final currentInfo = decoder.decode(dump);
    final bounds = currentInfo.cassetteType.washBounds;

    if (!bounds.contains(desiredValue)) {
      state = state.copyWith(
        errorMessage: 'Valeur hors bornes pour une cassette '
            '${currentInfo.cassetteType.displayName} (min ${bounds.min}, max ${bounds.max}).',
      );
      return;
    }

    state = state.copyWith(isWriting: true, clearError: true, lastWriteSucceeded: false);
    try {
      // Sauvegarde le dump "avant" pour garder une trace comparable.
      await _ref.read(dumpStorageProvider).autoSave(dump);

      final protocol = _ref.read(eepromProtocolProvider);
      final byteValue = desiredValue ^ offsets.washCountXorKey;
      final updatedDump = await protocol.writeByteVerified(
        offsets.washCountOffset,
        byteValue,
      );

      state = state.copyWith(
        currentDump: updatedDump,
        isWriting: false,
        lastWriteSucceeded: true,
      );
      await _ref.read(dumpStorageProvider).autoSave(updatedDump);
      _ref.read(historyProvider.notifier).refresh();
    } on SerialException catch (e) {
      state = state.copyWith(isWriting: false, errorMessage: e.message);
    } catch (e) {
      state = state.copyWith(isWriting: false, errorMessage: 'Erreur inattendue : $e');
    }
  }
}

final readerProvider = StateNotifierProvider<ReaderNotifier, ReaderState>((ref) {
  return ReaderNotifier(ref);
});
