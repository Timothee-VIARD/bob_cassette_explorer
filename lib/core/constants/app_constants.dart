/// Constantes globales de l'application, alignees sur le cahier des charges.
class AppConstants {
  AppConstants._();

  static const String appName = 'Bob Cassette Explorer';
  static const String appVersion = '1.0.0';

  /// Vitesse du port serie imposee par le firmware (section 8).
  static const int baudRate = 115200;

  /// Taille par defaut d'un dump EEPROM 24C02 (section 4 : reponse 256 octets).
  static const int defaultEepromSize = 256;

  /// Adresse I2C par defaut de l'EEPROM 24C02 (section 5, module Decodage).
  static const int defaultEepromAddress = 0x50;

  /// Delai d'attente (ms) avant de considerer une commande serie en timeout.
  /// Marge augmentee : une lecture EEPROM complete enchaine 256 acces I2C,
  /// et certains drivers USB-serie (clones CH340 notamment) ajoutent une
  /// latence non negligeable par paquet.
  static const int serialTimeoutMs = 5000;

  /// Delai (ms) apres l'ouverture du port avant d'envoyer une commande.
  /// L'Arduino Uno redemarre automatiquement a l'ouverture du port serie
  /// (toggle DTR) ; il faut laisser le bootloader puis `setup()` se
  /// terminer avant de dialoguer, sous peine de perdre la premiere trame.
  static const int postConnectDelayMs = 2000;

  /// Version de firmware attendue par cette version du logiciel (protocole
  /// de trame avec en-tete 0xAA 0x55 + checksum). Sert a detecter une
  /// carte qui n'a pas ete reflashee avec le firmware fourni.
  static const String expectedFirmwareVersion = 'BobExplorer-1.1';

  /// Nombre d'octets affiches par ligne dans le hex viewer (style HxD).
  static const int hexViewerBytesPerRow = 16;
}

/// Octets d'en-tete (magic bytes) place en tete de chaque trame de donnees
/// envoyee par le firmware (ex. reponse a la commande 'L'). Permet a
/// l'application de se resynchroniser automatiquement si des octets
/// perimes trainent dans le buffer serie, au lieu de decaler tout le dump.
class FrameSync {
  FrameSync._();

  static const int byte1 = 0xAA;
  static const int byte2 = 0x55;
}

/// Commandes du protocole binaire Arduino <-> Flutter (section 7).
///
/// Le PC pilote entierement l'Arduino : aucune logique specifique a la
/// cassette Bob n'est integree au firmware.
class SerialCommand {
  SerialCommand._();

  /// L : Lire l'EEPROM -> renvoie [AppConstants.defaultEepromSize] octets.
  static const int read = 0x4C; // 'L'

  /// W : Ecrire un ou plusieurs octets (evolution future, non utilise en v1).
  static const int write = 0x57; // 'W'

  /// S : Scanner le bus I2C.
  static const int scan = 0x53; // 'S'

  /// I : Retourner les informations (adresse, taille, etc.).
  static const int info = 0x49; // 'I'

  /// V : Version du firmware.
  static const int version = 0x56; // 'V'
}
