import 'dart:convert';
import 'dart:typed_data';

/// Represente un dump memoire complet, tel que lu depuis l'EEPROM ou
/// rechargee depuis le disque (module Sauvegarde / module Historique).
class EepromDump {
  EepromDump({
    required this.bytes,
    required this.capturedAt,
    this.sourcePort,
    this.label,
  });

  final Uint8List bytes;
  final DateTime capturedAt;
  final String? sourcePort;
  final String? label;

  int get length => bytes.length;

  /// Nom de fichier suggere, format `AAAA-MM-JJ_HH-mm.bin` (section 6,
  /// "Sauvegarde automatique").
  String suggestedFileName(String extension) {
    String two(int v) => v.toString().padLeft(2, '0');
    final d = capturedAt;
    return '${d.year}-${two(d.month)}-${two(d.day)}_'
        '${two(d.hour)}-${two(d.minute)}-${two(d.second)}.$extension';
  }

  // ---------------------------------------------------------------------
  // Formats de sauvegarde (module Sauvegarde, section 5) : .bin/.hex/.json
  // ---------------------------------------------------------------------

  /// Format `.bin` : octets bruts.
  Uint8List toBin() => bytes;

  factory EepromDump.fromBin(
    Uint8List raw, {
    DateTime? capturedAt,
    String? label,
  }) {
    return EepromDump(
      bytes: raw,
      capturedAt: capturedAt ?? DateTime.now(),
      label: label,
    );
  }

  /// Format `.hex` : une ligne hexadecimale par octet, lisible et
  /// diffable, inspiree du format Intel HEX simplifie.
  String toHexText() {
    final buffer = StringBuffer();
    for (var offset = 0; offset < bytes.length; offset += 16) {
      final end = (offset + 16 > bytes.length) ? bytes.length : offset + 16;
      final row = bytes.sublist(offset, end);
      final hex = row
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join(' ');
      buffer.writeln(
        '${offset.toRadixString(16).padLeft(4, '0').toUpperCase()}  $hex',
      );
    }
    return buffer.toString();
  }

  factory EepromDump.fromHexText(
    String text, {
    DateTime? capturedAt,
    String? label,
  }) {
    final result = <int>[];
    for (final line in text.split('\n')) {
      final trimmed = line.trim();
      if (trimmed.isEmpty) continue;
      final parts = trimmed.split(RegExp(r'\s+'));
      // Ignore le premier token s'il s'agit de l'offset (4 hex chars).
      final tokens = parts.length > 1 && parts.first.length == 4
          ? parts.sublist(1)
          : parts;
      for (final token in tokens) {
        final value = int.tryParse(token, radix: 16);
        if (value != null) result.add(value);
      }
    }
    return EepromDump(
      bytes: Uint8List.fromList(result),
      capturedAt: capturedAt ?? DateTime.now(),
      label: label,
    );
  }

  /// Format `.json` : metadonnees + octets encodes en base64.
  Map<String, dynamic> toJson() => {
        'capturedAt': capturedAt.toIso8601String(),
        'sourcePort': sourcePort,
        'label': label,
        'length': bytes.length,
        'dataBase64': base64Encode(bytes),
      };

  factory EepromDump.fromJson(Map<String, dynamic> json) {
    return EepromDump(
      bytes: base64Decode(json['dataBase64'] as String),
      capturedAt: DateTime.parse(json['capturedAt'] as String),
      sourcePort: json['sourcePort'] as String?,
      label: json['label'] as String?,
    );
  }

  String toJsonString() => const JsonEncoder.withIndent('  ').convert(toJson());

  factory EepromDump.fromJsonString(String source) =>
      EepromDump.fromJson(jsonDecode(source) as Map<String, dynamic>);
}
