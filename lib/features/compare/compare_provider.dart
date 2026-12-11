import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/comparison_result.dart';
import '../../core/models/eeprom_dump.dart';

/// Module Comparaison (section 5) : choisir Dump A / Dump B puis
/// comparer ; toutes les differences seront colorees dans l'UI.
class CompareState {
  const CompareState({this.dumpA, this.dumpB, this.result});

  final EepromDump? dumpA;
  final EepromDump? dumpB;
  final ComparisonResult? result;

  CompareState copyWith({
    EepromDump? dumpA,
    EepromDump? dumpB,
    ComparisonResult? result,
    bool clearResult = false,
  }) {
    return CompareState(
      dumpA: dumpA ?? this.dumpA,
      dumpB: dumpB ?? this.dumpB,
      result: clearResult ? null : (result ?? this.result),
    );
  }
}

class CompareNotifier extends StateNotifier<CompareState> {
  CompareNotifier() : super(const CompareState());

  /// La comparaison est relancee automatiquement des que les deux dumps
  /// sont disponibles : plus besoin d'un bouton "Comparer".
  void setDumpA(EepromDump dump) {
    _update(CompareState(dumpA: dump, dumpB: state.dumpB));
  }

  void setDumpB(EepromDump dump) {
    _update(CompareState(dumpA: state.dumpA, dumpB: dump));
  }

  void swap() {
    _update(CompareState(dumpA: state.dumpB, dumpB: state.dumpA));
  }

  void clearA() => _update(CompareState(dumpB: state.dumpB));

  void clearB() => _update(CompareState(dumpA: state.dumpA));

  void compare() => _update(state);

  void _update(CompareState next) {
    final a = next.dumpA;
    final b = next.dumpB;
    state = CompareState(
      dumpA: a,
      dumpB: b,
      result: (a != null && b != null) ? ComparisonResult.compare(a, b) : null,
    );
  }

  void reset() {
    state = const CompareState();
  }
}

final compareProvider = StateNotifierProvider<CompareNotifier, CompareState>((ref) {
  return CompareNotifier();
});
