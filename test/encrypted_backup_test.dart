import 'dart:io';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_cipher.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_archive_service.dart';
import 'package:lotus_erp/features/settings/backup_restore/data/backup_restore_service.dart';
import 'backup_restore_test_support.dart';

void main() {
  test(
      'multi-block encryption rejects changed bytes, truncation and wrong keys',
      () async {
    final root = await Directory.systemTemp.createTemp('lotus-cipher-');
    addTearDown(() => root.delete(recursive: true));
    final input = File('${root.path}/input');
    final encrypted = File('${root.path}/sealed');
    final decoded = File('${root.path}/opened');
    final key = BackupCipher.generate();
    await input.writeAsBytes(Uint8List(1048581)..last = 99);
    await BackupCipher.encrypt(input, encrypted, key);
    await BackupCipher.decrypt(encrypted, decoded, key);
    expect((await decoded.readAsBytes()).last, 99);
    await decoded.delete();
    await expectLater(
        BackupCipher.decrypt(encrypted, decoded, BackupCipher.generate()),
        throwsA(isA<BackupKeyRequired>()));
    final data = await encrypted.readAsBytes();
    data.last ^= 1;
    await encrypted.writeAsBytes(data);
    await expectLater(BackupCipher.decrypt(encrypted, decoded, key),
        throwsA(isA<BackupKeyRequired>()));
    expect(await decoded.exists(), false);
    await encrypted.writeAsBytes(data.sublist(0, data.length - 1));
    await expectLater(
        BackupCipher.decrypt(encrypted, decoded, key), throwsFormatException);
  });

  for (final legacy in [false, true]) {
    test(
        'restore on another installation, encrypted rollback copy, legacy=$legacy',
        () async {
      final a =
          BackupFixture(await Directory.systemTemp.createTemp('lotus-a-'));
      final b =
          BackupFixture(await Directory.systemTemp.createTemp('lotus-b-'));
      addTearDown(() => a.directory.delete(recursive: true));
      addTearDown(() => b.directory.delete(recursive: true));
      await a.seed(amount: 123);
      await b.seed(amount: 456);
      final old = legacy ? null : BackupCipher.generate();
      final key = BackupCipher.generate();
      final record = await BackupArchiveService(a.locations, key: old)
          .create(a.locations.local.path, await a.preferences.read());
      final file = File(record.localPath!);
      expect(await BackupCipher.protected(file), !legacy);
      final restore = BackupRestoreService(b.locations, b.preferences,
          key: key, clearSession: () async {});
      if (!legacy) {
        await expectLater(
            restore.prepare(file), throwsA(isA<BackupKeyRequired>()));
        expect(await restore.pending.exists(), false);
      }
      await expectLater(
          restore.prepare(file, recoveryKey: old, expectedId: 'different'),
          throwsStateError);
      await restore.prepare(file, recoveryKey: old, expectedId: record.id);
      expect(b.amount(), 456);
      expect(await restore.applyPending(), true);
      expect(b.amount(), 123);
      final rollback = await b.locations.recovery
          .list()
          .where((e) => e.path.endsWith('.lotusbackup'))
          .single as File;
      expect(await BackupCipher.protected(rollback), true);
      await restore.prepare(rollback);
      expect(await restore.applyPending(), true);
      expect(b.amount(), 456);
    });
  }
}
