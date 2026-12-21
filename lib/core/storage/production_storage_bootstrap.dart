import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import 'storage_layout.dart';
import 'storage_layout_store.dart';

/// Resolves the business-data folder before any database connection is opened.
final class ProductionStorageBootstrap {
  ProductionStorageBootstrap(this.appDataDirectory,
      {this.installedRoot, List<Directory>? protectedTemporaryDirectories})
      : protectedTemporaryDirectories = protectedTemporaryDirectories ??
            [
              Directory.systemTemp,
              if (Platform.isWindows &&
                  (Platform.environment['TEMP']?.trim().isNotEmpty ?? false))
                Directory(Platform.environment['TEMP']!),
              if (Platform.isWindows &&
                  (Platform.environment['TMP']?.trim().isNotEmpty ?? false))
                Directory(Platform.environment['TMP']!),
            ];

  static const dataFolderName = 'Data';
  static const choiceFileName = 'storage-choice.txt';
  static const manifestFileName = 'storage-layout.json';
  static const pendingFileName = 'storage-layout.pending.json';
  static const installerRootFileName = 'storage-root.txt';
  static const installerIdFileName = 'storage-id.txt';

  final Directory appDataDirectory;
  final Directory? installedRoot;
  final List<Directory> protectedTemporaryDirectories;

  Future<Directory> resolve() async {
    final store = StorageLayoutStore(
      File(p.join(appDataDirectory.path, manifestFileName)),
    );
    final current = await store.read();
    if (current != null) {
      validatePermanentRoot(current.defaultDataRoot);
      if (!await store.isAvailable(current, 'core')) {
        throw StorageUnavailableException(current.defaultDataRoot);
      }
      await syncInstallerHints(current);
      return Directory(current.defaultDataRoot);
    }

    final legacy = Directory(p.join(appDataDirectory.path, dataFolderName));
    final choice = File(p.join(appDataDirectory.path, choiceFileName));
    final pending = File(p.join(appDataDirectory.path, pendingFileName));
    StorageLayout layout;
    if (await pending.exists()) {
      layout = (await StorageLayoutStore(pending).read())!;
    } else {
      final installed = installedRoot;
      if (installed != null) {
        final nested = Directory(p.join(installed.path, 'Business Data'));
        final sibling = Directory('${installed.path} Data');
        if (await _hasLegacyRecords(nested) ||
            await _hasLegacyRecords(sibling) ||
            await File(p.join(appDataDirectory.path, installerIdFileName))
                .exists() ||
            await File(p.join(appDataDirectory.path, installerRootFileName))
                .exists()) {
          throw const FormatException(
              'Existing Lotus ERP records or storage settings were found. Recover the storage layout or a verified backup before continuing.');
        }
        if (!await choice.exists() && !await _hasLegacyRecords(legacy)) {
          throw const FormatException(
              'Installation settings are missing. Repair Lotus ERP before opening a new shop.');
        }
      }
      if (await _hasLegacyRecords(legacy)) {
        if (await choice.exists()) await choice.delete();
        return legacy;
      }
      final selected = await choice.exists()
          ? (await choice.readAsString()).trim()
          : legacy.path;
      layout = StorageLayout(
        installationId: const Uuid().v4(),
        defaultDataRoot: selected,
      );
      await StorageLayoutStore(pending).save(layout);
    }

    validatePermanentRoot(layout.defaultDataRoot);

    final volume = Directory(p.rootPrefix(layout.defaultDataRoot));
    if (!await volume.exists()) {
      throw StorageUnavailableException(layout.defaultDataRoot);
    }
    await store.claimFreshRoot(layout, 'core');
    await store.save(layout);
    await syncInstallerHints(layout);
    if (await choice.exists()) await choice.delete();
    if (await pending.exists()) await pending.delete();
    return Directory(layout.defaultDataRoot);
  }

  void validatePermanentRoot(String dataRoot) {
    final candidate = p.normalize(p.absolute(dataRoot));
    for (final directory in protectedTemporaryDirectories) {
      final tempRoot = p.normalize(directory.absolute.path);
      if (p.equals(candidate, tempRoot) || p.isWithin(tempRoot, candidate)) {
        throw const FormatException(
          'Choose a business-data folder outside Windows temporary files.',
        );
      }
    }
  }

  Future<bool> _hasLegacyRecords(Directory root) async {
    if (!await root.exists()) return false;
    return !(await root.list(followLinks: false).isEmpty);
  }

  Future<void> syncInstallerHints(StorageLayout layout) async {
    final file = File(p.join(appDataDirectory.path, installerRootFileName));
    if (!await file.exists() ||
        (await file.readAsString()).trim() != layout.defaultDataRoot) {
      await file.writeAsString(layout.defaultDataRoot, flush: true);
    }
    final id = File(p.join(appDataDirectory.path, installerIdFileName));
    if (!await id.exists() ||
        (await id.readAsString()).trim() != layout.installationId) {
      await id.writeAsString(layout.installationId, flush: true);
    }
  }
}

final class StorageUnavailableException implements Exception {
  const StorageUnavailableException(this.path);
  final String path;

  @override
  String toString() =>
      'Business data is unavailable at $path. Reconnect the selected drive and retry.';
}
