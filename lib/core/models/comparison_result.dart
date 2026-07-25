import 'eeprom_dump.dart';

/// Une difference ponctuelle entre deux dumps (module Comparaison,
/// section 5) : adresse, valeur avant, valeur apres.
class ByteDifference {
  const ByteDifference({
    required this.address,
    required this.before,
    required this.after,
  });

  final int address;
  final int before;
  final int after;

  String get addressHex => '0x${address.toRadixString(16).padLeft(4, '0').toUpperCase()}';
  String get beforeHex => before.toRadixString(16).padLeft(2, '0').toUpperCase();
  String get afterHex => after.toRadixString(16).padLeft(2, '0').toUpperCase();
}

/// Resultat complet de la comparaison entre un "Dump A" et un "Dump B".
class ComparisonResult {
  ComparisonResult({
    required this.dumpA,
    required this.dumpB,
    required this.differences,
  });

  final EepromDump dumpA;
  final EepromDump dumpB;
  final List<ByteDifference> differences;

  bool get areIdentical => differences.isEmpty;
  int get differenceCount => differences.length;

  /// Compare octet par octet ; si les tailles different, seules les
  /// adresses communes sont comparees et le surplus est ignore.
  factory ComparisonResult.compare(EepromDump dumpA, EepromDump dumpB) {
    final length = dumpA.length < dumpB.length ? dumpA.length : dumpB.length;
    final diffs = <ByteDifference>[];
    for (var i = 0; i < length; i++) {
      if (dumpA.bytes[i] != dumpB.bytes[i]) {
        diffs.add(
          ByteDifference(
            address: i,
            before: dumpA.bytes[i],
            after: dumpB.bytes[i],
          ),
        );
      }
    }
    return ComparisonResult(dumpA: dumpA, dumpB: dumpB, differences: diffs);
  }
}
