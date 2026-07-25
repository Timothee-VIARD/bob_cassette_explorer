/// Informations renvoyees par la commande firmware 'I' (section 7).
class FirmwareInfo {
  const FirmwareInfo({required this.eepromAddress, required this.eepromSize});

  final int eepromAddress;
  final int eepromSize;

  String get addressHex => '0x${eepromAddress.toRadixString(16).padLeft(2, '0').toUpperCase()}';
}
