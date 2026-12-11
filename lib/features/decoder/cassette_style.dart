import 'package:flutter/material.dart';

import '../../app/theme/app_theme.dart';
import '../hex_viewer/hex_viewer_widget.dart';
import 'bob_cassette_info.dart';
import 'decoder_service.dart';

/// Couleurs / icones partagees pour representer une cassette dans l'UI.
extension CassetteTypeStyle on CassetteType {
  Color color(ColorScheme scheme) {
    switch (this) {
      case CassetteType.classique:
        return AppTheme.popColor;
      case CassetteType.entretien:
        return AppTheme.rockColor;
      case CassetteType.inconnu:
        return scheme.outline;
    }
  }

  IconData get icon {
    switch (this) {
      case CassetteType.classique:
        return Icons.water_drop_outlined;
      case CassetteType.entretien:
        return Icons.cleaning_services_outlined;
      case CassetteType.inconnu:
        return Icons.help_outline;
    }
  }
}

Color cassetteFieldColor(CassetteFieldKind kind) {
  switch (kind) {
    case CassetteFieldKind.uuid:
      return const Color(0xFF8E6CEF);
    case CassetteFieldKind.type:
      return const Color(0xFF1FA2A6);
    case CassetteFieldKind.washCount:
      return const Color(0xFFF2A007);
  }
}

/// Zones du Hex Viewer correspondant aux champs decodes de la cassette.
List<HexRegion> cassetteHexRegions(DecoderService decoder, BobCassetteInfo info) {
  return [
    for (final f in decoder.fieldsFor(info))
      HexRegion(
        start: f.start,
        length: f.length,
        color: cassetteFieldColor(f.kind),
        label: f.name,
      ),
  ];
}
