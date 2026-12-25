import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/storage/company_workspace.dart';
import 'package:lotus_erp/database/local_database/shop_database_helper.dart';
import 'package:lotus_erp/database/local_database/shop_database_schema.dart';
import 'package:lotus_erp/features/authentication/data/local_account_repository.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  const first = CompanyWorkspace.primary();
  test(
      'returning from a second shop keeps the original business and vault paths',
      () async {
    final folder = await Directory.systemTemp.createTemp('lotus-workspaces-');
    addTearDown(() => folder.delete(recursive: true));
    final b =
        first.destination(localOwner: 'owner-A', verifiedOwner: 'owner-B');
    final c = CompanyWorkspace.decode(b.encode())
        .destination(localOwner: 'owner-B', verifiedOwner: 'owner-C');
    final again =
        c.destination(localOwner: 'owner-C', verifiedOwner: 'owner-A');
    expect(again.secondary, isFalse);
    expect(again.scoped('session'), first.scoped('session'));
    expect(b.scoped('session'), isNot(first.scoped('session')));
    expect(c.scoped('drive'), isNot(b.scoped('drive')));
    expect(c.preferencePrefix.startsWith(first.preferencePrefix), isFalse);
    expect(b.matches('owner-B'), isTrue);
    expect(b.matches('owner-C'), isFalse);
    for (final entry in [(first, 'A'), (b, 'B'), (c, 'C')]) {
      final path = await entry.$1.directory(folder);
      await File('${path.path}/business.sqlite').writeAsString(entry.$2);
    }
    for (final entry in [
      (again, 'A'),
      (CompanyWorkspace.decode(b.encode()), 'B'),
      (c, 'C')
    ]) {
      final path = await entry.$1.directory(folder);
      expect(
          await File('${path.path}/business.sqlite').readAsString(), entry.$2);
    }
  });
  test('registration reads the owner only from the selected local profile',
      () async {
    sqfliteFfiInit();
    final root = await Directory.systemTemp.createTemp('lotus-registration-');
    addTearDown(() => root.delete(recursive: true));
    Future<Database> open(Directory dir) => databaseFactoryFfi.openDatabase(
          p.join(dir.path, 'erp_master_db.db'),
          options: OpenDatabaseOptions(
              version: ShopDatabaseSchema.currentVersion,
              onCreate: ShopDatabaseSchema.create),
        );
    LocalAccountRepository accounts(Database db) =>
        LocalAccountRepository(helper: ShopDatabaseHelper.forTesting(db));
    final original = await open(root);
    addTearDown(original.close);
    Future<void> register(Database db, String uid) => accounts(db).create({
          'uid': uid,
          'username': 'test@example.com',
          'email': 'test@example.com',
          'name': 'Test owner',
          'mobile': '9876543210',
          'created_at': '2026-01-01',
          'updated_at': '2026-01-01',
        });
    await register(original, 'existing');
    final folder = await first.directory(root);
    expect(folder.path, first.path(root.path));
    if (CompanyWorkspace.testCompany) {
      expect(first.secondary, isFalse);
      expect(first.preferencePrefix, isNot('flutter.'));
      expect(first.scoped('session'), isNot('session'));
      expect(p.isWithin(root.path, folder.path), isTrue);
      final isolated = await open(folder);
      expect(await accounts(isolated).read(), isNull);
      await register(isolated, 'new');
      await isolated.close();
      final reopened = await open(await first.directory(root));
      addTearDown(reopened.close);
      expect((await accounts(reopened).read())?['uid'], 'new');
    } else {
      expect(folder.path, root.path);
      expect(first.scoped('session'), 'session');
      expect(first.preferencePrefix, 'flutter.');
    }
    expect((await accounts(original).read())?['uid'], 'existing');
  });
  test('rejects invalid selection paths and cross-company credentials', () {
    final target = first.destination(localOwner: 'A', verifiedOwner: 'B');
    expect(() => CompanyWorkspace.decode('{"original":"abc","selected":"../"}'),
        throwsFormatException);
    expect(() => target.destination(localOwner: 'A', verifiedOwner: 'C'),
        throwsStateError);
    expect(target.destination(localOwner: null, verifiedOwner: 'A').secondary,
        isFalse);
  });
}
