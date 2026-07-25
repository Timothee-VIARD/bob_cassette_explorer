import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'protocol/eeprom_protocol.dart';
import 'serial/serial_service.dart';
import 'storage/dump_storage.dart';
import '../features/decoder/decoder_service.dart';

/// Instance unique du service serie, partagee par toute l'application
/// (module Connexion, module Lecture...).
final serialServiceProvider = Provider<SerialService>((ref) {
  final service = SerialService();
  ref.onDispose(service.dispose);
  return service;
});

/// Couche protocole au-dessus du service serie.
final eepromProtocolProvider = Provider<EepromProtocol>((ref) {
  return EepromProtocol(ref.watch(serialServiceProvider));
});

/// Service de persistance des dumps (sauvegarde + historique).
final dumpStorageProvider = Provider<DumpStorage>((ref) => DumpStorage());

/// Service de decodage des donnees de la cassette Bob.
final decoderServiceProvider = Provider<DecoderService>((ref) => DecoderService());
