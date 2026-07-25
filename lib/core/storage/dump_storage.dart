import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/eeprom_dump.dart';

/// Gere la persistance des dumps sur disque : module Sauvegarde (.bin,
/// .hex, .json) et module Historique (liste des lectures passees,
/// section 5 et 6 "Sauvegarde automatique").
class DumpStorage {
  Directory? _historyDir;

  /// Dossier applicatif ou sont stockes tous les dumps par defaut :
  /// `<Documents>/BobCassetteExplorer/history`.
  Future<Directory> historyDirectory() async {
    if (_historyDir != null) return _historyDir!;
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'BobCassetteExplorer', 'history'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _historyDir = dir;
    return dir;
  }

  /// Sauvegarde automatique a chaque lecture (section 6), nommee
  /// `AAAA-MM-JJ_HH-mm-ss.bin`.
  Future<File> autoSave(EepromDump dump) async {
    final dir = await historyDirectory();
    final file = File(p.join(dir.path, dump.suggestedFileName('bin')));
    await file.writeAsBytes(dump.toBin());
    return file;
  }

  /// Sauvegarde explicite dans un format choisi par l'utilisateur.
  Future<File> saveAs(EepromDump dump, String path, {required String format}) async {
    final file = File(path);
    switch (format) {
      case 'bin':
        await file.writeAsBytes(dump.toBin());
        break;
      case 'hex':
        await file.writeAsString(dump.toHexText());
        break;
      case 'json':
        await file.writeAsString(dump.toJsonString());
        break;
      default:
        throw ArgumentError('Format inconnu : $format');
    }
    return file;
  }

  /// Charge un dump depuis un fichier, en detectant le format via
  /// l'extension.
  Future<EepromDump> loadFrom(String path) async {
    final file = File(path);
    final extension = p.extension(path).replaceFirst('.', '').toLowerCase();
    switch (extension) {
      case 'bin':
        final bytes = await file.readAsBytes();
        return EepromDump.fromBin(
          bytes,
          capturedAt: await file.lastModified(),
          label: p.basenameWithoutExtension(path),
        );
      case 'hex':
        final text = await file.readAsString();
        return EepromDump.fromHexText(
          text,
          capturedAt: await file.lastModified(),
          label: p.basenameWithoutExtension(path),
        );
      case 'json':
        final text = await file.readAsString();
        return EepromDump.fromJson(jsonDecode(text) as Map<String, dynamic>);
      default:
        throw ArgumentError('Extension non prise en charge : .$extension');
    }
  }

  /// Liste l'historique des lectures, du plus recent au plus ancien
  /// (module Historique, section 5).
  Future<List<File>> listHistory() async {
    final dir = await historyDirectory();
    final entries = await dir
        .list()
        .where((entity) => entity is File && entity.path.endsWith('.bin'))
        .cast<File>()
        .toList();
    entries.sort((a, b) => b.statSync().modified.compareTo(a.statSync().modified));
    return entries;
  }

  /// Supprime une entree de l'historique.
  Future<void> deleteHistoryEntry(File file) async {
    if (await file.exists()) {
      await file.delete();
    }
  }
}
