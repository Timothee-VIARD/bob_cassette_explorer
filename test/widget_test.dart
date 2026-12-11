import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:bob_cassette_explorer/core/models/eeprom_dump.dart';
import 'package:bob_cassette_explorer/features/decoder/bob_cassette_info.dart';
import 'package:bob_cassette_explorer/features/decoder/decoder_service.dart';

EepromDump _dump({required String type, required int washes}) {
  final bytes = Uint8List(256);
  const uuid = '4118d28f-5371-42a6-a54c-bf5e1c52e2e2';
  bytes.setRange(0x01, 0x01 + uuid.length, uuid.codeUnits);
  bytes.setRange(0x90, 0x90 + type.length, type.codeUnits);
  bytes[0xA1] = washes ^ 0x50;
  return EepromDump(bytes: bytes, capturedAt: DateTime(2026));
}

void main() {
  final decoder = DecoderService();

  test('"Classique" est affichée comme cassette Pop', () {
    final info = decoder.decode(_dump(type: 'Classique', washes: 12));
    expect(info.cassetteType, CassetteType.classique);
    expect(info.cassetteType.displayName, 'Pop');
    expect(info.washCount, 12);
    expect(info.uuid, '4118d28f-5371-42a6-a54c-bf5e1c52e2e2');
    expect(info.cassetteType.washBounds.max, 30);
  });

  test('"Entretien" est affichée comme cassette Rock\'n\'roll', () {
    final info = decoder.decode(_dump(type: 'Entretien', washes: 1));
    expect(info.cassetteType, CassetteType.entretien);
    expect(info.cassetteType.displayName, "Rock'n'roll");
    expect(info.cassetteType.washBounds.max, 1);
  });

  test('un type inconnu bloque l\'écriture', () {
    final info = decoder.decode(_dump(type: 'Autre', washes: 3));
    expect(info.cassetteType, CassetteType.inconnu);
    expect(info.rawTypeLabel, 'Autre');
    expect(info.cassetteType.washBounds.isEditable, isFalse);
  });

  test('fieldAt identifie l\'octet des lavages', () {
    final info = decoder.decode(_dump(type: 'Classique', washes: 5));
    expect(decoder.fieldAt(0xA1, info)?.kind, CassetteFieldKind.washCount);
    expect(decoder.fieldAt(0x05, info)?.kind, CassetteFieldKind.uuid);
    expect(decoder.fieldAt(0x50, info), isNull);
  });
}
