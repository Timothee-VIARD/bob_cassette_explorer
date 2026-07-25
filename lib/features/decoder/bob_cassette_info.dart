/// Informations decodees d'une cassette Bob (module Decodage, section 5).
///
/// Ces champs correspondent a l'exemple du cahier des charges :
///   UUID              4118d28f...
///   Type              Classique
///   Lavages           0
///   Adresse EEPROM    0x50
///
/// Note : `washCount` represente les lavages RESTANTS (la cassette part a
/// 30 et decompte), pas le nombre de lavages deja effectues.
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
  entretien,
  inconnu;

  String get label {
    switch (this) {
      case CassetteType.classique:
        return 'Classique';
      case CassetteType.entretien:
        return 'Entretien';
      case CassetteType.inconnu:
        return 'Inconnu';
    }
  }

  static CassetteType fromByte(int byte) {
    switch (byte) {
      case 0x00:
        return CassetteType.classique;
      case 0x01:
        return CassetteType.entretien;
      default:
        return CassetteType.inconnu;
    }
  }

  /// La cassette Bob stocke en realite le type sous forme de texte ASCII
  /// (ex. "Classique"), pas sous forme d'octet code. On matche donc sur le
  /// libelle, insensible a la casse et aux espaces superflus.
  static CassetteType fromLabel(String label) {
    final normalized = label.trim().toLowerCase();
    for (final type in CassetteType.values) {
      if (type.label.toLowerCase() == normalized) return type;
    }
    return CassetteType.inconnu;
  }
}
