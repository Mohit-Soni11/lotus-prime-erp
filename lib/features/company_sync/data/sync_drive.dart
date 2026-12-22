import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import '../../settings/backup_restore/data/google_drive_backup_service.dart';
import '../../settings/backup_restore/domain/backup_record.dart';
import 'realtime_store.dart';

/// A reference is the raw SHA-256 of a verified encrypted Drive object.
/// At 32 bytes it is shorter than the header of any legacy encrypted layer.
class DriveReference {
  static const length = 32;
  static bool matches(SyncHead part) => part.bytes == length;
  static List<int> bytes(String hash) => [
        for (var i = 0; i < hash.length; i += 2)
          int.parse(hash.substring(i, i + 2), radix: 16)
      ];
  static String digest(String hash) => sha256.convert(bytes(hash)).toString();

  static Future<({SyncHead head, File file})> upload(
      SyncDrive drive, SyncHead part, File file) async {
    await drive.put(part, file);
    final reference = await File('${file.path}.ref')
        .writeAsBytes(bytes(part.sha256), flush: true);
    return (
      file: reference,
      head: SyncHead(part.revision, part.writer, part.copy, digest(part.sha256),
          length, part.key,
          parents: part.parents)
    );
  }
}

abstract interface class SyncDrive {
  Future<bool> available(SyncHead head);
  Future<void> put(SyncHead part, File payload);
  Future<File> fetch(SyncHead part, Directory scratch);
  Future<void> retire(Set<String> copies);
}

/// One inventory per sync operation. Ordinary backups use another namespace
/// and an independent owner recovery key.
class GoogleSyncDrive implements SyncDrive {
  GoogleSyncDrive(String uid, this.email, this.connect,
      {this.interactive = false})
      : scope =
            'lotus-live-${kReleaseMode ? 'prod' : 'dev'}-${sha256.convert(utf8.encode(uid)).toString().substring(0, 32)}';
  final String email, scope;
  final bool interactive;
  final Future<GoogleDriveBackupService> Function() connect;
  Future<GoogleDriveBackupService>? _connection;
  Future<List<BackupRecord>>? _catalog;
  static const _paused = SyncFailure(
      'Sync pending. Check internet, Drive storage and the owner connection in Backup & Restore.');
  static const _missing = SyncFailure(
      'The latest Google Drive copy is incomplete. Retry with the original account or sync again from the billing PC.');

  Future<GoogleDriveBackupService> _open() async {
    final drive = await connect();
    final auth = drive.auth;
    final connected = auth.connected;
    if (!connected && !interactive) {
      throw const SyncFailure(
          'Connect the owner’s Google Drive in Backup & Restore to use company sync.');
    }
    try {
      if (!connected) await auth.signInFor(email);
      final address =
          interactive ? (await auth.verifiedIdentity()).email : auth.email;
      if (address == null ||
          address.trim().toLowerCase() != email.trim().toLowerCase()) {
        throw const SyncFailure(
            'Select the Google account matching the verified Lotus ERP owner.');
      }
      return drive;
    } catch (_) {
      if (!connected) await auth.forgetLocalConnection();
      rethrow;
    }
  }

  Future<T> _run<T>(Future<T> Function(GoogleDriveBackupService) action) async {
    try {
      return await action(await (_connection ??= _open()));
    } on SyncFailure {
      rethrow;
    } catch (_) {
      throw _paused;
    }
  }

  Future<BackupRecord?> _find(
      GoogleDriveBackupService drive, SyncHead part) async {
    final entries = await (_catalog ??= drive.list(liveScope: scope));
    for (final item in entries) {
      if (item.id == part.copy &&
          item.name == 'LotusSync-${part.copy}.bin' &&
          item.size > 0 &&
          RegExp(r'^[a-f0-9]{64}$').hasMatch(item.sha256) &&
          DriveReference.digest(item.sha256) == part.sha256) {
        return item;
      }
    }
    return null;
  }

  @override
  Future<bool> available(SyncHead head) => _run((drive) async {
        for (final part in head.chain.where(DriveReference.matches)) {
          if (await _find(drive, part) == null) return false;
        }
        return true;
      });

  @override
  Future<void> put(SyncHead part, File payload) => _run((drive) async {
        await drive.upload(
            BackupRecord(
                id: part.copy,
                sha256: part.sha256,
                name: 'LotusSync-${part.copy}.bin',
                size: part.bytes,
                createdAt: DateTime.now().toUtc(),
                localPath: payload.path),
            liveScope: scope);
        _catalog = null;
      });

  @override
  Future<File> fetch(SyncHead part, Directory scratch) => _run((drive) async {
        final record = await _find(drive, part);
        if (record == null) throw _missing;
        return drive.download(record, scratch);
      });

  @override
  Future<void> retire(Set<String> copies) => _run((drive) async {
        await drive.retireLiveCopies(scope, copies);
        _catalog = null;
      });
}
