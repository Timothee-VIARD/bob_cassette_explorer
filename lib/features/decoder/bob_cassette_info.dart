/// Bornes valides pour le compteur de lavages restants, en fonction de la
/// capacite physique du reservoir de la cassette (module Ecriture,
/// section 9, etape 10). Le firmware Bob d'origine n'effectue AUCUNE
/// verification de bornes (voir dekuNukem/bob_cassette_rewinder : on peut
/// y ecrire "111 lavages" sans probleme) ; c'est donc a l'application de
/// s'assurer qu'on n'ecrit pas une valeur physiquement absurde.
class WashBounds {
  const WashBounds({required this.min, required this.max});

  final int min;
  final int max;

  int clamp(int value) => value.clamp(min, max);

  bool contains(int value) => value >= min && value <= max;
}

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
///
/// D'apres la documentation officielle Daan Tech, il existe deux
/// cassettes : la "Pop" (detergent + rincage, 30 lavages) et la
/// "Rock'n'roll" (nettoyant/detartrant, 1 seul lavage, a utiliser tous les
/// 90 cycles). Seule la chaine "Classique" a ete confirmee sur un dump
/// reel ; le libelle exact stocke pour la seconde cassette n'est pas
/// encore confirme, `rockAndRoll` est donc une hypothese a valider.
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

  /// Nombre de lavages restants valides pour ce type de cassette, base sur
  /// la capacite physique du reservoir (voir doc utilisateur Daan Tech).
  WashBounds get washBounds {
    switch (this) {
      case CassetteType.classique:
        return const WashBounds(min: 0, max: 30);
      case CassetteType.rockAndRoll:
        return const WashBounds(min: 0, max: 1);
      case CassetteType.inconnu:
        // Type non reconnu : on retombe sur les bornes les plus larges
        // connues (cassette "Classique") par prudence plutot que
        // d'autoriser n'importe quelle valeur.
        return const WashBounds(min: 0, max: 30);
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
