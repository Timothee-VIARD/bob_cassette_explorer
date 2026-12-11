import '../../core/constants/app_constants.dart';
import '../../core/models/eeprom_dump.dart';
import '../../core/utils/hex_utils.dart';
import 'bob_cassette_info.dart';

/// Decode automatiquement le contenu connu d'une cassette Bob a partir
/// d'un dump brut (module Decodage, section 5).
///
/// NOTE : la disposition exacte de la memoire de la cassette Bob n'a pas
/// encore ete entierement retro-ingenieree en interne (section 6, "Reverse
/// Engineering"). Les offsets ci-dessous sont donc regroupes dans
/// [DecoderOffsets] afin d'etre facilement ajustes.
///
/// Structure confirmee (24C02, 256 octets), recoupee avec le travail de
/// retro-ingenierie publique de dekuNukem sur les cassettes Bob
/// (https://github.com/dekuNukem/bob_cassette_rewinder) :
///   - offset 0x01..0x25 : UUID stocke en texte ASCII, terminee par 0x00
///     (ex. "4118d28f-5371-42a6-a54c-bf5e1c52e2e2").
///   - offset 0x90..0x9F : type de cassette en texte ASCII (ex.
///     "Classique"), terminee par 0x00.
///   - offset 0xA1 : lavages RESTANTS (et non effectues), sur 1 octet,
///     legerement obfusque par un simple XOR avec 0x50 :
///       lavages_restants = octetLu XOR 0x50
///     La cassette part a 30 lavages restants et decompte a chaque usage.
///     Ce simple XOR n'est pas une securite, juste une obfuscation basique
///     (aucune verification d'integrite/bornes cote machine).
class DecoderOffsets {
  const DecoderOffsets({
    this.uuidOffset = 0x01,
    this.uuidMaxLength = 40,
    this.typeOffset = 0x90,
    this.typeMaxLength = 16,
    this.washCountOffset = 0xA1,
    this.washCountXorKey = 0x50,
  });

  final int uuidOffset;
  final int uuidMaxLength;
  final int typeOffset;
  final int typeMaxLength;
  final int washCountOffset; // 1 octet, lavages restants, obfusque par XOR
  final int washCountXorKey;
}

/// Zone memoire identifiee dans le dump (pour le surlignage du Hex Viewer
/// et l'interpretation des differences dans le module Comparaison).
enum CassetteFieldKind { uuid, type, washCount }

class CassetteField {
  const CassetteField({required this.kind, required this.start, required this.length});

  final CassetteFieldKind kind;
  final int start;
  final int length;

  bool contains(int offset) => offset >= start && offset < start + length;

  String get name {
    switch (kind) {
      case CassetteFieldKind.uuid:
        return 'UUID';
      case CassetteFieldKind.type:
        return 'Type de cassette';
      case CassetteFieldKind.washCount:
        return 'Lavages restants';
    }
  }
}

class DecoderService {
  DecoderService({this.offsets = const DecoderOffsets()});

  final DecoderOffsets offsets;

  /// Zones connues du dump, avec la longueur reellement occupee par les
  /// chaines decodees (terminateur 0x00 inclus).
  List<CassetteField> fieldsFor(BobCassetteInfo info) {
    return [
      CassetteField(
        kind: CassetteFieldKind.uuid,
        start: offsets.uuidOffset,
        length: info.uuid.isEmpty ? 1 : info.uuid.length + 1,
      ),
      CassetteField(
        kind: CassetteFieldKind.type,
        start: offsets.typeOffset,
        length: info.rawTypeLabel.isEmpty ? 1 : info.rawTypeLabel.length + 1,
      ),
      CassetteField(
        kind: CassetteFieldKind.washCount,
        start: offsets.washCountOffset,
        length: 1,
      ),
    ];
  }

  CassetteField? fieldAt(int offset, BobCassetteInfo info) {
    for (final field in fieldsFor(info)) {
      if (field.contains(offset)) return field;
    }
    return null;
  }

  BobCassetteInfo decode(
    EepromDump dump, {
    int eepromAddress = AppConstants.defaultEepromAddress,
  }) {
    final bytes = dump.bytes;

    final uuid = offsets.uuidOffset < bytes.length
        ? HexUtils.extractAsciiString(bytes, offsets.uuidOffset, offsets.uuidMaxLength)
        : '';

    final typeLabel = offsets.typeOffset < bytes.length
        ? HexUtils.extractAsciiString(bytes, offsets.typeOffset, offsets.typeMaxLength)
        : '';
    final type = CassetteType.fromLabel(typeLabel);

    final washesRemaining = offsets.washCountOffset < bytes.length
        ? bytes[offsets.washCountOffset] ^ offsets.washCountXorKey
        : 0;

    return BobCassetteInfo(
      uuid: uuid,
      cassetteType: type,
      rawTypeLabel: typeLabel,
      washCount: washesRemaining,
      eepromAddress: eepromAddress,
    );
  }
}
