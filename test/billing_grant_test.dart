import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/company_sync/application/billing_grant.dart';
import 'package:lotus_erp/features/company_sync/data/sync_binding.dart';
import 'package:sqlite3/sqlite3.dart';

void main() {
  test(
      'billing permission expiring at commit rolls back the bill and tag together',
      () async {
    final db = sqlite3.openInMemory();
    var now = DateTime.utc(2026, 1, 1);
    final grant = BillingGrant(now: () => now);
    addTearDown(() {
      grant.dispose();
      db.dispose();
    });
    db.execute(
        "CREATE TABLE stock(tag TEXT PRIMARY KEY, available INTEGER); INSERT INTO stock VALUES ('ring',1); CREATE TABLE bills(id INTEGER PRIMARY KEY);");
    final issued = now.millisecondsSinceEpoch;
    final binding = SyncBinding('user', 'device', BillingAccess.active, 1,
        until: issued + 60000, grantedAt: issued);
    var commits = 0;
    grant
      ..attach(db)
      ..install(binding)
      ..onCommit = () => commits++;
    db.execute(
        "BEGIN; INSERT INTO bills VALUES(1); UPDATE stock SET available=0;");
    now = now.add(const Duration(seconds: 60));
    expect(() => db.execute('COMMIT'), throwsA(isA<SqliteException>()));
    expect(db.select('SELECT * FROM bills'), isEmpty);
    expect(db.select('SELECT * FROM stock').single['available'], 1);
    await Future<void>.delayed(Duration.zero);
    expect(commits, 0);
    grant.install(
        binding.change(BillingAccess.active, 2, until: issued + 180000));
    db.execute(
        "BEGIN; INSERT INTO bills VALUES(1); UPDATE stock SET available=0; COMMIT;");
    await Future<void>.delayed(Duration.zero);
    expect(commits, 1);
    expect(db.select('SELECT * FROM bills').length, 1);
    grant.lock();
    expect(() => db.execute('INSERT INTO bills VALUES(2)'),
        throwsA(isA<SqliteException>()));
    expect(db.select('SELECT * FROM bills').length, 1);
    now = DateTime.fromMillisecondsSinceEpoch(issued - 1);
    grant.install(binding);
    expect(grant.writable, isFalse);
  });
}
