import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/company_sync/application/billing_grant.dart';
import 'package:lotus_erp/features/company_sync/data/sync_binding.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test(
      'local sales outlive the cloud deadline, explicit revocation rolls back bill and tag together',
      () async {
    final db = sqlite3.openInMemory();
    final grant = BillingGrant();
    addTearDown(() {
      grant.dispose();
      db.dispose();
    });
    db.execute(
        "CREATE TABLE stock(tag TEXT PRIMARY KEY, available INTEGER); INSERT INTO stock VALUES ('ring',1); CREATE TABLE bills(id INTEGER PRIMARY KEY);");
    final issued =
        DateTime.now().subtract(const Duration(days: 8)).millisecondsSinceEpoch;
    final binding = SyncBinding('user', 'device', BillingAccess.active, 1,
        until: issued + 60000, grantedAt: issued);
    var commits = 0;
    grant
      ..attach(db)
      ..install(binding)
      ..onCommit = () => commits++;
    db.execute(
        "BEGIN; INSERT INTO bills VALUES(1); UPDATE stock SET available=0;");
    expect(binding.allowedAt(DateTime.now().millisecondsSinceEpoch), isFalse);
    expect(grant.writable, isTrue);
    db.execute('COMMIT');
    await Future<void>.delayed(Duration.zero);
    expect(commits, 1);
    expect(db.select('SELECT * FROM stock').single['available'], 0);
    db.execute(
        "BEGIN; INSERT INTO bills VALUES(2); UPDATE stock SET available=1;");
    grant.install(binding.change(BillingAccess.revoked, 1));
    expect(() => db.execute('COMMIT'), throwsA(isA<SqliteException>()));
    expect(db.select('SELECT * FROM stock').single['available'], 0);
    await Future<void>.delayed(Duration.zero);
    expect(commits, 1);
    expect(db.select('SELECT * FROM bills').length, 1);
    grant.lock();
    expect(() => db.execute('INSERT INTO bills VALUES(2)'),
        throwsA(isA<SqliteException>()));
    expect(db.select('SELECT * FROM bills').length, 1);
    grant.install(binding.change(BillingAccess.released, 1));
    expect(grant.writable, isFalse);
  });
}
