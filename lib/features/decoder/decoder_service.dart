import '../../core/constants/app_constants.dart';
import '../../core/models/eeprom_dump.dart';
import '../../core/utils/hex_utils.dart';
import 'bob_cassette_info.dart';

/// Decode automatiquement le contenu connu d'une cassette Bob a partir
/// d'un dump brut (module Decodage, section 5).
///
/// NOTE : la disposition exacte de la memoire de la cassette Bob n'a pas
/// encore ete entierement retro-ingenieree (section 6, "Reverse
/// Engineering"). Les offsets ci-dessous sont donc regroupes dans
/// [DecoderOffsets] afin d'etre facilement ajustes des que de nouvelles
/// zones seront identifiees, sans toucher a la logique de decodage.
class DecoderOffsets {
  const DecoderOffsets({
    this.uuidOffset = 0x00,
    this.typeOffset = 0x10,
    this.washCountOffset = 0x11,
  });

  final int uuidOffset; // 16 octets
  final int typeOffset; // 1 octet
  final int washCountOffset; // 1 octet (0-255 lavages)
}

class DecoderService {
  DecoderService({this.offsets = const DecoderOffsets()});

  final DecoderOffsets offsets;

  BobCassetteInfo decode(
    EepromDump dump, {
    int eepromAddress = AppConstants.defaultEepromAddress,
  }) {
    final bytes = dump.bytes;

    final uuid = bytes.length >= offsets.uuidOffset + 16
        ? HexUtils.bytesToUuid(bytes, offsets.uuidOffset)
        : '';

    final type = offsets.typeOffset < bytes.length
        ? CassetteType.fromByte(bytes[offsets.typeOffset])
        : CassetteType.inconnu;

    final washCount = offsets.washCountOffset < bytes.length
        ? bytes[offsets.washCountOffset]
        : 0;

    return BobCassetteInfo(
      uuid: uuid,
      cassetteType: type,
      washCount: washCount,
      eepromAddress: eepromAddress,
    );
  }
}
