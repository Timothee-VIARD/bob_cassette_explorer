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

  void setDumpA(EepromDump dump) {
    state = state.copyWith(dumpA: dump, clearResult: true);
  }

  void setDumpB(EepromDump dump) {
    state = state.copyWith(dumpB: dump, clearResult: true);
  }

  void compare() {
    final a = state.dumpA;
    final b = state.dumpB;
    if (a == null || b == null) return;
    state = state.copyWith(result: ComparisonResult.compare(a, b));
  }

  void reset() {
    state = const CompareState();
  }
}

final compareProvider = StateNotifierProvider<CompareNotifier, CompareState>((ref) {
  return CompareNotifier();
});
