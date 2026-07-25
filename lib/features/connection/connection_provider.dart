import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/app_constants.dart';
import '../../core/providers.dart';
import '../../core/serial/serial_service.dart';

/// Etat du module Connexion (section 5) : ports disponibles, port
/// selectionne, statut de connexion, erreur eventuelle.
class ConnectionState {
  const ConnectionState({
    this.availablePorts = const [],
    this.selectedPort,
    this.isConnected = false,
    this.isConnecting = false,
    this.errorMessage,
    this.firmwareVersion,
    this.firmwareOutdated = false,
  });

  final List<String> availablePorts;
  final String? selectedPort;
  final bool isConnected;
  final bool isConnecting;
  final String? errorMessage;
  final String? firmwareVersion;
  final bool firmwareOutdated;

  ConnectionState copyWith({
    List<String>? availablePorts,
    String? selectedPort,
    bool? isConnected,
    bool? isConnecting,
    String? errorMessage,
    bool clearError = false,
    String? firmwareVersion,
    bool clearFirmwareVersion = false,
    bool? firmwareOutdated,
  }) {
    return ConnectionState(
      availablePorts: availablePorts ?? this.availablePorts,
      selectedPort: selectedPort ?? this.selectedPort,
      isConnected: isConnected ?? this.isConnected,
      isConnecting: isConnecting ?? this.isConnecting,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      firmwareVersion: clearFirmwareVersion ? null : (firmwareVersion ?? this.firmwareVersion),
      firmwareOutdated: firmwareOutdated ?? this.firmwareOutdated,
    );
  }
}

class ConnectionNotifier extends StateNotifier<ConnectionState> {
  ConnectionNotifier(this._serial, this._protocolRef) : super(const ConnectionState()) {
    refreshPorts();
  }

  final SerialService _serial;
  final Ref _protocolRef;

  /// Rafraichit la liste des ports COM (bouton [Rafraîchir]).
  void refreshPorts() {
    final ports = _serial.listAvailablePorts();
    final autoDetected = _serial.detectArduinoPort();
    state = state.copyWith(
      availablePorts: ports,
      selectedPort: state.selectedPort ?? autoDetected ?? (ports.isNotEmpty ? ports.first : null),
      clearError: true,
    );
  }

  void selectPort(String port) {
    state = state.copyWith(selectedPort: port, clearError: true);
  }

  /// Bouton [Connecter].
  Future<void> connect() async {
    final port = state.selectedPort;
    if (port == null) {
      state = state.copyWith(errorMessage: 'Aucun port selectionne.');
      return;
    }
    state = state.copyWith(isConnecting: true, clearError: true);
    try {
      await _serial.connect(port);

      // L'ouverture du port declenche un reset automatique de l'Arduino
      // Uno (toggle DTR) : on laisse le bootloader + setup() se terminer
      // avant de dialoguer, sinon la premiere commande part dans le vide.
      await Future.delayed(
        const Duration(milliseconds: AppConstants.postConnectDelayMs),
      );
      _serial.flushBuffers();

      String? version;
      try {
        version = await _protocolRef.read(eepromProtocolProvider).getFirmwareVersion();
      } catch (_) {
        // La commande V est optionnelle selon la version du firmware.
        version = null;
      }
      final outdated = version != null && version != AppConstants.expectedFirmwareVersion;
      state = state.copyWith(
        isConnected: true,
        isConnecting: false,
        firmwareVersion: version,
        firmwareOutdated: outdated,
      );
    } on SerialException catch (e) {
      state = state.copyWith(
        isConnected: false,
        isConnecting: false,
        errorMessage: e.message,
      );
    }
  }

  /// Deconnexion explicite.
  Future<void> disconnect() async {
    await _serial.disconnect();
    state = state.copyWith(
      isConnected: false,
      clearFirmwareVersion: true,
      firmwareOutdated: false,
    );
  }
}

final connectionProvider =
    StateNotifierProvider<ConnectionNotifier, ConnectionState>((ref) {
  return ConnectionNotifier(ref.watch(serialServiceProvider), ref);
});
