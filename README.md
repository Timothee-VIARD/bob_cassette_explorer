# Bob Cassette Explorer

Implémentation Flutter Desktop du cahier des charges v1.0 : communication
avec un Arduino, lecture d'une EEPROM I²C 24C02, visualisation
hexadécimale, décodage des données de la cassette Bob, sauvegarde et
comparaison de dumps.

Seule écriture exposée : le compteur de lavages restants (étape 10,
voir plus bas), bornée selon le type de cassette et vérifiée par relecture.

## Architecture

Le code suit exactement l'arborescence demandée en section 3 :

```
lib/
  app/            thème, routes, configuration
  core/           code métier indépendant de l'UI
    serial/       communication série brute (flutter_libserialport)
    protocol/     commandes L/W/S/I/V -> objets métier
    models/       EepromDump, ComparisonResult, FirmwareInfo
    storage/      sauvegarde .bin/.hex/.json, historique
    utils/        conversions hexadécimales
    constants/    commandes série, tailles EEPROM, baud rate
  features/
    home/         coquille de navigation (NavigationRail)
    connection/   module Connexion
    reader/       module Lecture
    decoder/      module Décodage (cassette Bob)
    hex_viewer/   module Hex Viewer (façon HxD)
    compare/      module Comparaison
    history/      module Historique
    settings/     paramètres (thème, à propos)
  shared/         boutons, cartes, dialogues réutilisables

arduino/firmware/firmware.ino   firmware générique (section 7)
```

## Ce qui est implémenté

| Étape (section 9) | Fonctionnalité | État |
|---|---|---|
| 1 | Initialisation du projet Flutter | ✅ |
| 2 | Détection des ports série | ✅ (`SerialService.listAvailablePorts` + auto-détection) |
| 3 | Communication avec l'Arduino | ✅ (connexion 115200 bauds, timeout géré) |
| 4 | Lecture de l'EEPROM | ✅ (commande `L`, vérification de taille) |
| 5 | Visualisation hexadécimale | ✅ (offsets/hex/ASCII, surlignage, sélection) |
| 6 | Décodage des données de la cassette | ✅ (UUID, type, lavages — offsets ajustables, voir note ci-dessous) |
| 7 | Sauvegarde des dumps | ✅ (.bin/.hex/.json + sauvegarde automatique) |
| 8 | Comparaison de deux dumps | ✅ (tableau des différences colorées) |
| 9 | Historique des lectures | ✅ (liste, ouverture, suppression) |
| 10 | Écriture de l'EEPROM (optionnelle) | ✅ compteur de lavages, bornée et vérifiée |

Le firmware Arduino (`arduino/firmware/firmware.ino`) implémente les 5
commandes génériques `L`, `W`, `S`, `I`, `V` décrites en section 7, sans
aucune logique spécifique à la cassette Bob — le PC pilote tout, ce qui
prépare directement l'évolution vers un "EEPROM Explorer" générique
(section 9, "Évolutions possibles").

### Note sur le module Décodage

La disposition mémoire (24C02, 256 octets) a été recoupée avec le travail
de rétro-ingénierie public de dekuNukem sur les cassettes Bob
([dekuNukem/bob_cassette_rewinder](https://github.com/dekuNukem/bob_cassette_rewinder)) :

- `0x01` : UUID en texte ASCII, terminé par `0x00`.
- `0x90` : type de cassette en texte ASCII, terminé par `0x00` :
  `"Classique"` = cassette **Pop**, `"Entretien"` = cassette
  **Rock'n'roll**. L'interface affiche les noms commerciaux.
- `0xA1` : lavages **restants** (la cassette part à 30 et décompte), sur
  un octet légèrement obfusqué par XOR avec `0x50` — ni chiffrement ni
  vérification d'intégrité, juste une obfuscation basique côté machine.

Ces offsets sont regroupés dans `DecoderOffsets`
(`lib/features/decoder/decoder_service.dart`) pour rester ajustables si
d'autres champs sont identifiés (section 6, "Reverse Engineering").

## Dépannage : lectures incomplètes ou incohérentes

Si vous obtenez `Timeout : 0/256 octets reçus` par intermittence, ou des
valeurs différentes à chaque lecture alors que rien n'a été écrit sur la
cassette, il s'agit presque toujours d'une **désynchronisation de trame
série** plutôt que d'un problème matériel :

- L'Arduino Uno redémarre automatiquement à l'ouverture du port (toggle
  DTR) : la première commande envoyée trop tôt part dans le vide.
- Si une lecture précédente a expiré, l'Arduino a pu continuer d'émettre
  ; ces octets restent dans le buffer et décalent la lecture suivante.

Ces deux points sont maintenant traités : le firmware encadre chaque
lecture d'un en-tête `0xAA 0x55` + checksum XOR (voir `firmware.ino`), et
le logiciel PC (`EepromProtocol.readEeprom`) recherche cet en-tête avant
d'accepter les données, en ignorant tout octet périmé au lieu de décaler
le dump. Un délai est aussi respecté après connexion pour laisser le
bootloader se terminer, et les buffers sont vidés avant chaque commande.

**Important : reflashez la carte avec le firmware mis à jour** — l'ancien
firmware envoyait les 256 octets sans en-tête ni checksum et n'est plus
compatible avec cette version du logiciel PC.

## Écriture EEPROM : modifier les lavages restants

Depuis l'étape 10, l'onglet Lecture permet de modifier le compteur de
lavages restants directement sur la cassette :

- La plage autorisée dépend du **type de cassette détecté** :
  Pop (`Classique`) → 0 à 30 ; Rock'n'roll (`Entretien`) → 0 à 1 ;
  type inconnu → écriture désactivée. Le firmware Bob
  d'origine n'a aucune vérification de bornes ; c'est donc l'application
  qui empêche d'écrire une valeur physiquement absurde.
- Une **confirmation explicite** est demandée avant toute écriture.
- Le dump est **automatiquement sauvegardé dans l'historique avant et
  après** l'écriture, pour garder une trace comparable (module
  Comparaison).
- L'écriture est **vérifiée** : l'octet cible est relu juste après
  l'écriture, et une erreur explicite est levée s'il ne correspond pas à
  la valeur attendue.

Techniquement, la valeur est réencodée avec le même XOR `0x50` que celui
utilisé en lecture (`lavages_restants XOR 0x50`) avant d'être envoyée à
l'adresse `0xA1` via la commande firmware `W`.

## Prise en main

Ce dépôt contient uniquement le code Dart/Flutter et le firmware — il faut
générer les projets de plateforme avant de pouvoir compiler pour Windows :

```bash
flutter create --platforms=windows .
flutter pub get
flutter run -d windows
```

Le firmware s'installe séparément avec l'IDE Arduino ou `arduino-cli` sur
une carte Uno reliée à l'EEPROM 24C02 via I²C (SDA/SCL + pull-ups 4.7 kΩ).

## Dépendances clés

- `flutter_riverpod` — gestion d'état (section 8)
- `flutter_libserialport` — port série Windows/Linux/macOS
- `file_selector` — dialogues d'ouverture/enregistrement natifs
- `path_provider` — dossier d'historique applicatif
- `intl` — formatage des dates dans l'historique

## Évolutions prévues (section 6)

La structure `core/` (protocole générique, tailles configurables) et le
firmware générique sont conçus pour absorber sans réécriture :
prise en charge d'autres EEPROM (24C01/04/08/16), détection automatique
de capacité, plugins de décodage par type de cartouche, éditeur hexadécimal
avec écriture, et journal des opérations.
