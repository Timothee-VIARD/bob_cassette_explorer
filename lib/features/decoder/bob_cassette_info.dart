/// Informations decodees d'une cassette Bob (module Decodage, section 5).
///
/// Ces champs correspondent a l'exemple du cahier des charges :
///   UUID              4118d28f...
///   Type              Classique
///   Lavages           0
///   Adresse EEPROM    0x50
class BobCassetteInfo {
  const BobCassetteInfo({
    required this.uuid,
    required this.cassetteType,
    required this.washCount,
    required this.eepromAddress,
  });

  final String uuid;
  final CassetteType cassetteType;
  final int washCount;
  final int eepromAddress;

  String get eepromAddressHex =>
      '0x${eepromAddress.toRadixString(16).padLeft(2, '0').toUpperCase()}';
}

/// Types de cassette connus. La liste sera enrichie au fur et a mesure du
/// travail de reverse engineering (section 6).
enum CassetteType {
  classique,
  premium,
  inconnu;

  String get label {
    switch (this) {
      case CassetteType.classique:
        return 'Classique';
      case CassetteType.premium:
        return 'Premium';
      case CassetteType.inconnu:
        return 'Inconnu';
    }
  }

  static CassetteType fromByte(int byte) {
    switch (byte) {
      case 0x00:
        return CassetteType.classique;
      case 0x01:
        return CassetteType.premium;
      default:
        return CassetteType.inconnu;
    }
  }
}
