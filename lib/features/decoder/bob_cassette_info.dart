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

  /// Vrai si au moins deux valeurs sont possibles (sinon rien a modifier).
  bool get isEditable => max > min;
}

/// Informations decodees d'une cassette Bob (module Decodage, section 5).
///
/// Note : `washCount` represente les lavages RESTANTS (la cassette part a
/// 30 et decompte), pas le nombre de lavages deja effectues.
class BobCassetteInfo {
  const BobCassetteInfo({
    required this.uuid,
    required this.cassetteType,
    required this.rawTypeLabel,
    required this.washCount,
    required this.eepromAddress,
  });

  final String uuid;
  final CassetteType cassetteType;

  /// Libelle brut lu dans l'EEPROM (utile quand le type est inconnu).
  final String rawTypeLabel;
  final int washCount;
  final int eepromAddress;

  String get eepromAddressHex =>
      '0x${eepromAddress.toRadixString(16).padLeft(2, '0').toUpperCase()}';
}

/// Types de cassette connus.
///
/// D'apres la documentation officielle Daan Tech, il existe deux
/// cassettes : la "Pop" (detergent + rincage, 30 lavages) et la
/// "Rock'n'roll" (nettoyant/detartrant, 1 seul lavage, a utiliser tous les
/// 90 cycles). Dans l'EEPROM, elles sont respectivement identifiees par
/// les chaines ASCII "Classique" et "Entretien" ([eepromLabel]) ; l'UI
/// affiche les noms commerciaux ([displayName]).
enum CassetteType {
  classique,
  entretien,
  inconnu;

  /// Chaine stockee dans l'EEPROM a l'offset du type.
  String get eepromLabel {
    switch (this) {
      case CassetteType.classique:
        return 'Classique';
      case CassetteType.entretien:
        return 'Entretien';
      case CassetteType.inconnu:
        return '';
    }
  }

  /// Nom commercial affiche a l'utilisateur.
  String get displayName {
    switch (this) {
      case CassetteType.classique:
        return 'Pop';
      case CassetteType.entretien:
        return "Rock'n'roll";
      case CassetteType.inconnu:
        return 'Inconnue';
    }
  }

  /// Courte description de l'usage de la cassette.
  String get description {
    switch (this) {
      case CassetteType.classique:
        return 'Détergent + rinçage — 30 lavages';
      case CassetteType.entretien:
        return 'Nettoyant / détartrant — 1 lavage';
      case CassetteType.inconnu:
        return 'Type non reconnu';
    }
  }

  /// Nombre de lavages restants valides pour ce type de cassette, base sur
  /// la capacite physique du reservoir (voir doc utilisateur Daan Tech).
  WashBounds get washBounds {
    switch (this) {
      case CassetteType.classique:
        return const WashBounds(min: 0, max: 30);
      case CassetteType.entretien:
        return const WashBounds(min: 0, max: 1);
      case CassetteType.inconnu:
        // Type non reconnu : on ne connait pas la capacite du reservoir,
        // l'ecriture est donc volontairement bloquee (plage 0..0).
        return const WashBounds(min: 0, max: 0);
    }
  }

  /// La cassette Bob stocke le type sous forme de texte ASCII (ex.
  /// "Classique"). On matche sur ce libelle, insensible a la casse et aux
  /// espaces superflus.
  static CassetteType fromLabel(String label) {
    final normalized = label.trim().toLowerCase();
    for (final type in CassetteType.values) {
      if (type == CassetteType.inconnu) continue;
      if (type.eepromLabel.toLowerCase() == normalized) return type;
    }
    return CassetteType.inconnu;
  }
}
