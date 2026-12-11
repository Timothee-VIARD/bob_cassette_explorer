import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_libserialport/flutter_libserialport.dart';

import '../constants/app_constants.dart';

/// Erreur levee par [SerialService] pour une gestion centralisee (section 8).
class SerialException implements Exception {
  SerialException(this.message);
  final String message;

  @override
  String toString() => 'SerialException: $message';
}

/// Encapsule toute la communication avec l'Arduino (module Connexion,
/// section 5) : detection des ports COM, connexion/deconnexion, et
/// echange binaire brut avec le firmware (section 4).
///
/// Aucune logique metier (EEPROM, cassette Bob) ne vit ici : ce service ne
/// fait que transporter des octets, exactement comme le firmware.
class SerialService {
  SerialPort? _port;
  SerialPortReader? _reader;
  StreamSubscription<Uint8List>? _subscription;

  bool get isConnected => _port != null && _port!.isOpen;

  String? get currentPortName => _port?.name;

  /// Liste les ports COM disponibles sur la machine.
  List<String> listAvailablePorts() {
    return SerialPort.availablePorts;
  }

  /// Description lisible d'un port (ex. "Arduino Uno (COM5)"), ou `null`.
  String? describePort(String name) {
    try {
      final probe = SerialPort(name);
      final description = probe.description;
      probe.dispose();
      return (description == null || description.trim().isEmpty) ? null : description.trim();
    } catch (_) {
      return null;
    }
  }

  /// Tente de deviner automatiquement le port de l'Arduino en se basant sur
  /// le descripteur du produit USB (VID/PID Arduino Uno, ou nom generique).
  String? detectArduinoPort() {
    for (final name in SerialPort.availablePorts) {
      final probe = SerialPort(name);
      final description = probe.description ?? '';
      final manufacturer = probe.manufacturer ?? '';
      probe.dispose();
      final haystack = '$description $manufacturer'.toLowerCase();
      if (haystack.contains('arduino') ||
          haystack.contains('ch340') ||
          haystack.contains('usb-serial') ||
          haystack.contains('wch')) {
        return name;
      }
    }
    return null;
  }

  /// Ouvre la connexion sur le port donne a 115200 bauds (section 8).
  Future<void> connect(String portName) async {
    if (isConnected) {
      await disconnect();
    }

    final port = SerialPort(portName);
    if (!port.openReadWrite()) {
      final error = SerialPort.lastError;
      port.dispose();
      throw SerialException(
        'Impossible d\'ouvrir le port $portName : ${error?.message ?? 'erreur inconnue'}',
      );
    }

    final config = SerialPortConfig()
      ..baudRate = AppConstants.baudRate
      ..bits = 8
      ..parity = SerialPortParity.none
      ..stopBits = 1
      ..setFlowControl(SerialPortFlowControl.none);
    // Le port conserve cette config et la libere lui-meme dans
    // port.dispose() : surtout ne pas appeler config.dispose() ici, sinon
    // double liberation (sp_free_config) a la deconnexion -> crash natif
    // "_CrtIsValidHeapPointer" en Debug, corruption memoire en Release.
    port.config = config;

    _port = port;
  }

  /// Ferme proprement le port serie.
  Future<void> disconnect() async {
    await _subscription?.cancel();
    _subscription = null;
    _reader?.close();
    _reader = null;
    _port?.close();
    _port?.dispose();
    _port = null;
  }

  /// Vide les buffers RX/TX du port serie. A appeler avant chaque nouvelle
  /// commande : si l'echange precedent a time-out, l'Arduino peut avoir
  /// continue d'envoyer des octets qui traineraient sinon dans le buffer
  /// et decaleraient toute la reponse suivante.
  void flushBuffers() {
    final port = _port;
    if (port == null || !port.isOpen) return;
    port.flush();
  }

  /// Envoie une commande d'un octet et attend [expectedBytes] en reponse.
  ///
  /// Le protocole est purement binaire (section 8) : pas de texte sur le
  /// port serie hors mode debug.
  Future<Uint8List> sendCommand(int command, {int expectedBytes = 0}) async {
    final port = _port;
    if (port == null || !port.isOpen) {
      throw SerialException('Aucune connexion serie active.');
    }

    flushBuffers();
    _write(port, Uint8List.fromList([command]));

    if (expectedBytes == 0) {
      return Uint8List(0);
    }

    return _readExactly(port, expectedBytes);
  }

  /// Envoie une commande suivie d'un payload (utilise par la future
  /// commande d'ecriture 'W').
  Future<Uint8List> sendCommandWithPayload(
    int command,
    Uint8List payload, {
    int expectedBytes = 0,
  }) async {
    final port = _port;
    if (port == null || !port.isOpen) {
      throw SerialException('Aucune connexion serie active.');
    }

    flushBuffers();
    final buffer = Uint8List(1 + payload.length)
      ..[0] = command
      ..setRange(1, 1 + payload.length, payload);
    _write(port, buffer);

    if (expectedBytes == 0) {
      return Uint8List(0);
    }
    return _readExactly(port, expectedBytes);
  }

  /// Lit un unique octet, en attendant jusqu'a [timeoutMs] (null si rien
  /// n'arrive). Utilise pour la resynchronisation sur l'en-tete de trame
  /// (voir [EepromProtocol]).
  Future<int?> readByteOrNull({int timeoutMs = 200}) async {
    final port = _port;
    if (port == null || !port.isOpen) return null;
    final chunk = await _readUpTo(port, 1, timeoutMs);
    return chunk.isEmpty ? null : chunk.first;
  }

  /// Lit exactement [count] octets bruts, sans envoyer de commande.
  /// Utilise par [EepromProtocol] apres avoir valide l'en-tete de trame.
  Future<Uint8List> readRaw(int count) async {
    final port = _port;
    if (port == null || !port.isOpen) {
      throw SerialException('Aucune connexion serie active.');
    }
    return _readExactly(port, count);
  }

  Future<Uint8List> _readExactly(SerialPort port, int count) async {
    final result = await _readUpTo(port, count, AppConstants.serialTimeoutMs);
    if (result.length < count) {
      throw SerialException('Timeout : ${result.length}/$count octets recus.');
    }
    return result;
  }

  /// Lit jusqu'a [count] octets en au plus [timeoutMs].
  ///
  /// IMPORTANT : les lectures sont NON bloquantes et entrecoupees de
  /// `await Future.delayed` : le port serie est lu sur le thread UI, une
  /// lecture bloquante (sp_blocking_read) geleait donc toute l'interface
  /// pendant toute la duree du timeout.
  Future<Uint8List> _readUpTo(SerialPort port, int count, int timeoutMs) async {
    final result = BytesBuilder(copy: false);
    final deadline = DateTime.now().add(Duration(milliseconds: timeoutMs));
    while (result.length < count) {
      final Uint8List chunk;
      try {
        chunk = port.read(count - result.length); // non bloquant
      } on SerialPortError catch (e) {
        throw SerialException('Erreur de lecture sur le port : ${e.message}');
      }
      if (chunk.isNotEmpty) {
        result.add(chunk);
        continue;
      }
      if (DateTime.now().isAfter(deadline)) break;
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    return result.toBytes();
  }

  void _write(SerialPort port, Uint8List data) {
    try {
      port.write(data, timeout: 500);
    } on SerialPortError catch (e) {
      throw SerialException("Erreur d'ecriture sur le port : ${e.message}");
    }
  }

  void dispose() {
    unawaited(disconnect());
  }
}
