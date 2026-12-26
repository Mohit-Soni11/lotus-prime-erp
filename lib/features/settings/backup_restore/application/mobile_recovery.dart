import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart' show sha256;
import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../../authentication/domain/cloud_auth_gateway.dart';
import '../../../company_sync/data/realtime_store.dart';
import '../data/backup_cipher.dart';
import '../data/backup_file_safety.dart';
import '../data/google_drive_backup_service.dart';
import '../data/google_drive_auth.dart';
import '../domain/backup_record.dart';

/// The number is authenticated context, never an encryption key or a login.
/// Drive holds only the sealed archive key. The independently random wrapping
/// key lives in an immutable object under the verified Firebase owner's UID.
class MobileRecovery {
  MobileRecovery(this.drive, this.session, {this.storeFactory});
  final GoogleDriveBackupService drive;
  final CloudSession session;
  final RealtimeStore Function()? storeFactory;
  static final _cipher = AesGcm.with256bits();
  static bool isNumber(String input) => RegExp(r'^[0-9]{10}$').hasMatch(input);
  static const _size = 12 + 32 + 16;
  static const _failure =
      'No matching mobile recovery link. Check the number used during setup or use the original recovery key.';

  Future<void> enroll(String number, String key,
      {required String linkedSubject}) async {
    BackupCipher.validate(key);
    await _access(number, enrollKey: key, linkedSubject: linkedSubject);
  }

  Future<List<String>> unlock(String number) => _access(number);

  // Separate from legacy mobile links. Only a verified Firebase owner with
  // the corresponding Google identity can retrieve both halves.
  Future<void> enableOwnerRecovery(String key,
      {required String linkedSubject}) async {
    BackupCipher.validate(key);
    await _access(null, enrollKey: key, linkedSubject: linkedSubject);
  }

  Future<List<String>> ownerKeys() => _access(null);

  /// Used only after the owner selected a backup for restore. Installed
  /// Windows can also read an earlier project enrollment for the same
  /// Firebase UID and Google subject. Never enroll in the other scope.
  Future<List<String>> restoreKeys({bool? includeProject}) async {
    if (!(includeProject ?? (kReleaseMode && Platform.isWindows))) {
      return ownerKeys();
    }
    final verified = await drive.auth.verifiedIdentity();
    final keys = <String>{};
    Object? failure;
    for (final project in [false, true]) {
      try {
        keys.addAll(await _access(null,
            projectImport: project, installedOwner: verified));
      } catch (error) {
        failure ??= error;
      }
    }
    if (!drive.auth.connected || drive.auth.subject != verified.subject) {
      throw StateError('The Google account changed during recovery.');
    }
    if (keys.isEmpty && failure != null) throw failure;
    return keys.toList();
  }

  /// Only for explicit migration from the project. Enrollment and regular
  /// recovery always use this build's own scope.
  Future<List<String>> unlockProject(String number) =>
      _access(number, projectImport: true);

  Future<List<String>> _access(String? number,
      {String? enrollKey,
      String? linkedSubject,
      bool projectImport = false,
      VerifiedGoogleIdentity? installedOwner}) async {
    final automatic = number == null;
    if (number != null && !isNumber(number)) {
      throw StateError('Enter the registered 10-digit mobile number.');
    }
    final identity = installedOwner ?? await drive.auth.verifiedIdentity();
    if (identity.email.trim().toLowerCase() !=
            session.email.trim().toLowerCase() ||
        (linkedSubject != null && linkedSubject != identity.subject)) {
      throw StateError(
          'Use the same Google account as the verified Lotus ERP owner.');
    }
    final owner =
        sha256.convert(utf8.encode(session.uid)).toString().substring(0, 32);
    final kind = automatic ? 'owner' : 'recovery';
    final prefix = automatic ? 'Owner' : 'Recovery';
    final scope =
        'lotus-$kind-${(kReleaseMode || installedOwner != null) && !projectImport ? 'prod' : 'dev'}-$owner';
    final remote =
        storeFactory?.call() ?? RealtimeStore(session.uid, session.idToken);
    Directory? scratch;
    try {
      if (remote.uid != session.uid) {
        throw StateError('Sign in again with the original owner.');
      }
      final folder =
          scratch = await Directory.systemTemp.createTemp('lotus-recovery-');
      List<int> context(String id) => utf8.encode(jsonEncode([
            automatic ? 'lotus-owner-v2' : 'lotus-recovery-v1',
            scope,
            session.uid,
            identity.subject,
            id,
            if (number != null) number
          ]));

      Future<String?> read(BackupRecord item) async {
        if (item.size != _size || item.name != '$prefix-${item.id}.bin') {
          return null;
        }
        final secret =
            await remote.recoverySecret(item.id, projectImport: projectImport);
        if (secret == null) return null;
        final file = await drive.download(item, folder);
        final box = SecretBox.fromConcatenation(await file.readAsBytes(),
            nonceLength: 12, macLength: 16);
        try {
          final bytes = await _cipher.decrypt(box,
              secretKey: SecretKey(base64Url.decode(secret)),
              aad: context(item.id));
          return base64Url.encode(bytes);
        } on SecretBoxAuthenticationError {
          return null;
        }
      }

      final keys = <String>{};
      final items = await drive.list(liveScope: scope);
      if (enrollKey == null && items.isEmpty) {
        if (automatic) return const [];
        if (projectImport) {
          throw StateError(
              'No project mobile setup was found for this owner. Use the original key or a verified project backup on the original PC.');
        }
        throw StateError(
            'Mobile recovery has not been set up for this account in this version of Lotus ERP. A profile number alone cannot open a backup. Use your original key or choose the project backup on the original PC.');
      }
      for (final item in items) {
        final key = await read(item);
        if (key != null) keys.add(key);
      }
      if (enrollKey == null) {
        if (keys.isEmpty && !automatic) throw StateError(_failure);
        return keys.toList();
      }
      if (keys.contains(enrollKey)) return keys.toList();
      final id = const Uuid().v4();
      final wrapping = BackupCipher.generate();
      final sealed = await _cipher.encrypt(base64Url.decode(enrollKey),
          secretKey: SecretKey(base64Url.decode(wrapping)), aad: context(id));
      final file = await File('${folder.path}/wrapped.bin')
          .writeAsBytes(sealed.concatenation(), flush: true);
      final record = BackupRecord(
          id: id,
          name: '$prefix-$id.bin',
          createdAt: DateTime.now().toUtc(),
          size: await file.length(),
          localPath: file.path,
          sha256: await backupFileHash(file));
      await remote.recoverySecret(id, create: wrapping);
      final saved =
          record.uploaded(await drive.upload(record, liveScope: scope));
      if (await read(saved) != enrollKey) {
        throw StateError(
            'Setup could not be verified. Keep the original key and retry.');
      }
      return [enrollKey];
    } finally {
      remote.close();
      if (scratch != null) await deleteBackupEntity(scratch.path);
    }
  }
}

/// An owner can have backups protected on different computers. Let the normal
/// authenticated archive reader verify every candidate and the entire file.
Future<({T value, String key})> openWithRecoveryKeys<T>(
    List<String> keys, Future<T> Function(String key) verify) async {
  for (final key in keys) {
    try {
      return (value: await verify(key), key: key);
    } on BackupKeyRequired {
      continue;
    }
  }
  throw const BackupKeyRequired();
}
