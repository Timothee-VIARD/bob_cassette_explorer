import 'dart:typed_data';

/// Petites fonctions de conversion partagees entre les features
/// (hex_viewer, decoder, compare) pour eviter la duplication.
class HexUtils {
  HexUtils._();

  static String byteToHex(int byte) =>
      byte.toRadixString(16).padLeft(2, '0').toUpperCase();

  static String offsetToHex(int offset, {int width = 4}) =>
      offset.toRadixString(16).padLeft(width, '0').toUpperCase();

  /// Rendu ASCII "printable" d'un octet ; remplace le non imprimable par '.'
  static String byteToAscii(int byte) {
    if (byte >= 0x20 && byte <= 0x7E) {
      return String.fromCharCode(byte);
    }
    return '.';
  }

  /// Formatte une plage d'octets en chaine hexadecimale espacee.
  static String bytesToHexRow(List<int> row) =>
      row.map(byteToHex).join(' ');

  /// Extrait une chaine ASCII a partir d'une position donnee, jusqu'au
  /// premier octet nul ou non imprimable (utile pour le decodage de
  /// chaines UUID/texte dans le dump).
  static String extractAsciiString(Uint8List bytes, int start, int maxLength) {
    final buffer = StringBuffer();
    for (var i = start; i < bytes.length && i < start + maxLength; i++) {
      final b = bytes[i];
      if (b == 0) break;
      if (b < 0x20 || b > 0x7E) break;
      buffer.writeCharCode(b);
    }
    return buffer.toString();
  }

  /// Formatte 16 octets consecutifs en UUID lisible (8-4-4-4-12), tel
  /// qu'attendu par le module Decodage.
  static String bytesToUuid(Uint8List bytes, int start) {
    if (start + 16 > bytes.length) return '';
    final hex = bytes
        .sublist(start, start + 16)
        .map(byteToHex)
        .join()
        .toLowerCase();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20, 32)}';
  }
}
