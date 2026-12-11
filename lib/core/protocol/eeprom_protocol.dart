import 'dart:typed_data';

import '../constants/app_constants.dart';
import '../models/eeprom_dump.dart';
import '../models/firmware_info.dart';
import '../serial/serial_service.dart';

/// Traduit les commandes binaires du firmware (section 7) en appels
/// metier utilisables par les features (reader, connection...).
///
/// Le protocole est volontairement generique : ce fichier ne connait rien
/// de la cassette Bob, seulement de l'EEPROM et de l'Arduino, conformement
/// a la section 7 ("aucune logique specifique a la cassette Bob").
class EepromProtocol {
  EepromProtocol(this._serial);

  final SerialService _serial;

  /// Commande 'L' : lit l'integralite de l'EEPROM (256 octets pour une
  /// 24C02) et construit un [EepromDump] horodate.
  ///
  /// La trame renvoyee par le firmware est : `[0xAA][0x55][donnees][XOR]`.
  /// Avant de lire les donnees, on cherche l'en-tete `0xAA 0x55` octet par
  /// octet : si des octets perimes d'un echange precedent trainent encore
  /// dans le buffer (ex. apres un timeout), ils sont ainsi ignores au lieu
  /// de decaler tout le dump. Le checksum XOR final confirme l'integrite
  /// avant d'accepter la lecture.
  Future<EepromDump> readEeprom({
    int size = AppConstants.defaultEepromSize,
  }) async {
    await _serial.sendCommand(SerialCommand.read); // flush + envoie 'L'

    await _waitForSyncHeader();

    final bytes = await _serial.readRaw(size);
    if (bytes.length != size) {
      throw SerialException(
        'Lecture incomplete : ${bytes.length}/$size octets.',
      );
    }

    final checksumByte = await _serial.readRaw(1);
    final expectedChecksum = bytes.fold<int>(0, (acc, b) => acc ^ b);
    if (checksumByte.isEmpty || checksumByte.first != expectedChecksum) {
      throw SerialException(
        'Trame corrompue (checksum invalide) : reessayez la lecture.',
      );
    }

    return EepromDump(
      bytes: bytes,
      capturedAt: DateTime.now(),
      sourcePort: _serial.currentPortName,
    );
  }

  /// Cherche l'en-tete de synchronisation `0xAA 0x55` dans le flux
  /// entrant, en ignorant tout octet perime rencontre avant. Abandonne
  /// (timeout) si l'en-tete n'apparait pas dans un delai raisonnable.
  Future<void> _waitForSyncHeader() async {
    final deadline = DateTime.now().add(
      const Duration(milliseconds: AppConstants.serialTimeoutMs),
    );
    var matched = 0;
    while (matched < 2) {
      if (DateTime.now().isAfter(deadline)) {
        throw SerialException(
          'Synchronisation impossible : en-tete de trame introuvable. '
          'Verifiez que la carte a bien ete reflashee avec le firmware '
          'fourni (protocole avec en-tete 0xAA 0x55 + checksum) : un '
          'firmware plus ancien envoie les octets bruts sans en-tete.',
        );
      }
      final byte = await _serial.readByteOrNull(timeoutMs: 200);
      if (byte == null) continue;
      if (matched == 0) {
        matched = (byte == FrameSync.byte1) ? 1 : 0;
      } else {
        matched = (byte == FrameSync.byte2) ? 2 : (byte == FrameSync.byte1 ? 1 : 0);
      }
    }
  }

  /// Commande 'S' : scanne le bus I2C et retourne les adresses detectees.
  /// Le firmware renvoie un octet de compte suivi d'une adresse par octet.
  Future<List<int>> scanI2cBus() async {
    final countByte = await _serial.sendCommand(
      SerialCommand.scan,
      expectedBytes: 1,
    );
    final count = countByte.isEmpty ? 0 : countByte.first;
    if (count == 0) return const [];
    final addresses = await _serial.sendCommand(
      SerialCommand.scan,
      expectedBytes: count,
    );
    return addresses.toList();
  }

  /// Commande 'I' : recupere les informations EEPROM (adresse, taille).
  /// Format attendu : [adresseI2C, tailleHaut, tailleBas].
  Future<FirmwareInfo> getInfo() async {
    final bytes = await _serial.sendCommand(
      SerialCommand.info,
      expectedBytes: 3,
    );
    final address = bytes[0];
    final size = (bytes[1] << 8) | bytes[2];
    return FirmwareInfo(eepromAddress: address, eepromSize: size);
  }

  /// Commande 'V' : recupere la version du firmware (chaine ASCII de
  /// longueur fixe, terminee ou paddee par des zeros).
  Future<String> getFirmwareVersion({int length = 16}) async {
    final bytes = await _serial.sendCommand(
      SerialCommand.version,
      expectedBytes: length,
    );
    final end = bytes.indexOf(0);
    final trimmed = end == -1 ? bytes : bytes.sublist(0, end);
    return String.fromCharCodes(trimmed);
  }

  /// Commande 'W' (section 6/7, etape 10 de la feuille de route) : ecrit un
  /// octet a une adresse donnee, puis verifie l'ecriture en relisant
  /// l'integralite de l'EEPROM et en comparant l'octet cible. Retourne le
  /// nouveau dump complet (deja verifie) pour rafraichir l'UI d'un coup.
  ///
  /// Le firmware Bob d'origine n'a pas de retour de confirmation pour 'W' ;
  /// relire tout le dump est le moyen le plus simple et le plus fiable de
  /// s'assurer que l'ecriture a reellement pris effet, en s'appuyant sur le
  /// meme mecanisme de synchronisation (en-tete + checksum) que la lecture.
  Future<EepromDump> writeByteVerified(int address, int value) async {
    final expected = value & 0xFF;
    await writeByte(address, expected);

    // Laisse le cycle d'ecriture EEPROM se terminer (le firmware attend
    // deja 5 ms cote Arduino ; on ajoute une marge cote PC).
    await Future.delayed(const Duration(milliseconds: 30));

    final dump = await readEeprom();
    if (address >= dump.bytes.length || dump.bytes[address] != expected) {
      throw SerialException(
        'Echec de verification : l\'octet a l\'adresse '
        '0x${address.toRadixString(16).toUpperCase()} n\'a pas ete ecrit '
        'correctement. Reessayez.',
      );
    }
    return dump;
  }

  /// Commande 'W' (evolution future, section 6/7) : ecrit un octet a une
  /// adresse donnee, sans verification (utilisee par [writeByteVerified]).
  Future<void> writeByte(int address, int value) async {
    final payload = Uint8List.fromList([
      (address >> 8) & 0xFF,
      address & 0xFF,
      value & 0xFF,
    ]);
    await _serial.sendCommandWithPayload(SerialCommand.write, payload);
  }
}
