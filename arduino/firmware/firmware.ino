/*
  Bob Cassette Explorer - Firmware Arduino generique
  ---------------------------------------------------
  Section 7 du cahier des charges : le firmware reste generique.
  Le PC pilote entierement l'Arduino ; aucune logique specifique a la
  cassette Bob n'est integree ici.

  Protocole (section 4 et 8) :
    - Port serie 115200 bauds, protocole binaire, pas de texte hors debug.
    - Commande = 1 octet envoye par le PC.

  Commandes (section 7) :
    'L' : Lire l'EEPROM entiere  -> renvoie [0xAA][0x55][EEPROM_SIZE octets][XOR]
    'W' : Ecrire un ou plusieurs octets (payload : adrH, adrL, valeur)
    'S' : Scanner le bus I2C     -> renvoie [count][addr0]...[addrN]
    'I' : Infos EEPROM           -> renvoie [adresseI2C][tailleHaut][tailleBas]
    'V' : Version du firmware    -> renvoie 16 octets ASCII, paddes par 0

  Note (v1.1) : la reponse de 'L' est desormais encadree par un en-tete
  magique (0xAA 0x55) et un checksum XOR. Cela permet au logiciel PC de se
  resynchroniser automatiquement si des octets perimes trainent dans le
  buffer serie (ex. apres un timeout precedent), au lieu de decaler tout
  le dump lu.
*/

#include <Wire.h>

// ---------------------------------------------------------------------
// Configuration (section 9, evolutions possibles : detection automatique
// de la capacite memoire, prise en charge d'autres tailles d'EEPROM).
// ---------------------------------------------------------------------
static const uint8_t EEPROM_I2C_ADDRESS = 0x50; // Adresse par defaut 24C02
static const uint16_t EEPROM_SIZE = 256;         // 24C02 = 256 octets
static const char FIRMWARE_VERSION[] = "BobExplorer-1.1";

// ---------------------------------------------------------------------
// Setup
// ---------------------------------------------------------------------
void setup() {
  Serial.begin(115200);
  Wire.begin();
  while (!Serial) {
    ; // attente sur certaines cartes (Leonardo...)
  }
}

// ---------------------------------------------------------------------
// Boucle principale : attend une commande, l'execute.
// ---------------------------------------------------------------------
void loop() {
  if (Serial.available() > 0) {
    uint8_t command = Serial.read();

    switch (command) {
      case 'L':
        handleRead();
        break;
      case 'W':
        handleWrite();
        break;
      case 'S':
        handleScan();
        break;
      case 'I':
        handleInfo();
        break;
      case 'V':
        handleVersion();
        break;
      default:
        // Commande inconnue : ignoree silencieusement (protocole binaire
        // strict, pas de reponse texte hors mode debug).
        break;
    }
  }
}

// ---------------------------------------------------------------------
// 'L' : lit l'integralite de l'EEPROM et renvoie une trame :
//   [0xAA][0x55][256 octets de donnees][checksum XOR]
// L'en-tete et le checksum permettent au PC de detecter et de corriger
// tout decalage du flux serie (octets perimes, glitch USB...) au lieu de
// se retrouver avec un dump decale/faux a chaque lecture.
// ---------------------------------------------------------------------
void handleRead() {
  Serial.write((uint8_t)0xAA);
  Serial.write((uint8_t)0x55);

  uint8_t checksum = 0;
  for (uint16_t address = 0; address < EEPROM_SIZE; address++) {
    uint8_t value = eepromReadByte(address);
    checksum ^= value;
    Serial.write(value);
  }

  Serial.write(checksum);
}

// ---------------------------------------------------------------------
// 'W' : ecrit un octet a une adresse donnee.
// Payload attendu (bloquant, section 6 "evolution future") :
//   [adresseHaute][adresseBasse][valeur]
// ---------------------------------------------------------------------
void handleWrite() {
  while (Serial.available() < 3) {
    ; // attend le payload complet
  }
  uint8_t addrHigh = Serial.read();
  uint8_t addrLow = Serial.read();
  uint8_t value = Serial.read();
  uint16_t address = ((uint16_t)addrHigh << 8) | addrLow;

  eepromWriteByte(address, value);
}

// ---------------------------------------------------------------------
// 'S' : scanne le bus I2C, renvoie le nombre d'adresses trouvees puis
// chaque adresse (permet a l'appli de detecter l'EEPROM sans supposer
// une adresse fixe -- utile pour l'evolution "EEPROM Explorer generique").
// ---------------------------------------------------------------------
void handleScan() {
  uint8_t found[128];
  uint8_t count = 0;

  for (uint8_t address = 1; address < 127; address++) {
    Wire.beginTransmission(address);
    uint8_t error = Wire.endTransmission();
    if (error == 0 && count < 128) {
      found[count++] = address;
    }
  }

  Serial.write(count);
  for (uint8_t i = 0; i < count; i++) {
    Serial.write(found[i]);
  }
}

// ---------------------------------------------------------------------
// 'I' : renvoie [adresseI2C][tailleHaute][tailleBasse].
// ---------------------------------------------------------------------
void handleInfo() {
  Serial.write(EEPROM_I2C_ADDRESS);
  Serial.write((uint8_t)((EEPROM_SIZE >> 8) & 0xFF));
  Serial.write((uint8_t)(EEPROM_SIZE & 0xFF));
}

// ---------------------------------------------------------------------
// 'V' : renvoie la version du firmware sur 16 octets, paddee par des 0.
// ---------------------------------------------------------------------
void handleVersion() {
  const uint8_t length = 16;
  uint8_t sent = 0;
  for (; sent < sizeof(FIRMWARE_VERSION) - 1 && sent < length; sent++) {
    Serial.write((uint8_t)FIRMWARE_VERSION[sent]);
  }
  for (; sent < length; sent++) {
    Serial.write((uint8_t)0);
  }
}

// ---------------------------------------------------------------------
// Acces bas niveau EEPROM I2C (24C02 : adresse sur 1 octet).
// ---------------------------------------------------------------------
uint8_t eepromReadByte(uint16_t address) {
  Wire.beginTransmission(EEPROM_I2C_ADDRESS);
  Wire.write((uint8_t)(address & 0xFF));
  Wire.endTransmission();

  Wire.requestFrom((int)EEPROM_I2C_ADDRESS, 1);
  if (Wire.available()) {
    return Wire.read();
  }
  return 0xFF;
}

void eepromWriteByte(uint16_t address, uint8_t value) {
  Wire.beginTransmission(EEPROM_I2C_ADDRESS);
  Wire.write((uint8_t)(address & 0xFF));
  Wire.write(value);
  Wire.endTransmission();
  delay(5); // cycle d'ecriture EEPROM (datasheet 24C02 : ~5 ms)
}
