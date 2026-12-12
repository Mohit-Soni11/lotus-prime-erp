import 'dart:convert';

import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/finance/ledger/data/finance_day_closure_repository.dart';
import 'package:lotus_erp/features/finance/ledger/data/finance_session_closure_repository.dart';

void main() {
  late AppDatabase db;
  late FinanceSessionClosureRepository repository;
  final day = DateTime(2026, 11, 25, 14);

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repository = FinanceSessionClosureRepository(db);
  });
  tearDown(() => db.close());

  Map<String, num> denominations() => {
        '500': 0,
        '200': 0,
        '100': 0,
        '50': 0,
        '20': 0,
        '10': 0,
        'coins': 0,
      };

  test('stores numbered session snapshots without permanently locking the day',
      () async {
    expect(
      await repository.closeSession(
        day,
        closingCash: 0,
        physicalBank: 0,
        closedBy: 'owner-1',
        denominationCount: denominations(),
      ),
      isTrue,
    );
    expect(await repository.sessionCount(day), 1);
    expect(await FinanceDayClosureRepository(db).isClosed(day), isFalse);

    final rows = await db.customSelect('''
      SELECT session_number, denomination_json, snapshot_json
      FROM finance_session_closures WHERE day_key = '20261125'
    ''').get();
    expect(rows, hasLength(1));
    expect(rows.single.read<int>('session_number'), 1);
    expect(
      jsonDecode(rows.single.read<String>('denomination_json')),
      containsPair('500', 0),
    );
    expect(
      jsonDecode(rows.single.read<String>('snapshot_json')),
      containsPair('version', 2),
    );
  });

  test('allows multiple reconciled closes for one business date', () async {
    for (var session = 0; session < 2; session++) {
      expect(
        await repository.closeSession(
          day,
          closingCash: 0,
          physicalBank: 0,
          closedBy: 'owner-1',
          denominationCount: denominations(),
        ),
        isTrue,
      );
    }

    final rows = await db.customSelect('''
      SELECT session_number FROM finance_session_closures
      WHERE day_key = '20261125' ORDER BY session_number
    ''').get();
    expect(rows.map((row) => row.read<int>('session_number')), [1, 2]);
    expect(await FinanceDayClosureRepository(db).isClosed(day), isFalse);
  });

  test('one session snapshot covers all days since the prior closing',
      () async {
    final previousDay = DateTime(2026, 11, 21, 12);
    for (final (id, date, amount) in [
      ('prior-income', previousDay, 100.0),
      ('today-income', day, 50.0),
    ]) {
      await db.into(db.cashTransactions).insert(
            CashTransactionsCompanion.insert(
              txnId: id,
              txnDate: date,
              type: 'INCOME',
              category: 'GOLD_REPAIR_INCOME',
              paymentMode: const drift.Value('CASH'),
              amount: drift.Value(amount),
            ),
          );
    }
    expect(
      await repository.closeSession(
        day,
        periodStart: previousDay,
        closingCash: 150,
        physicalBank: 0,
        closedBy: 'owner-1',
        denominationCount: {...denominations(), 'coins': 150},
      ),
      isTrue,
    );
    final row = await db.customSelect('''
      SELECT snapshot_json FROM finance_session_closures
      WHERE day_key = '20261125'
    ''').getSingle();
    final snapshot =
        jsonDecode(row.read<String>('snapshot_json')) as Map<String, dynamic>;
    final coverage = snapshot['coverage'] as Map<String, dynamic>;
    expect(snapshot['version'], 3);
    expect(coverage['moneyIn'], 150);
    expect(coverage['closingTotal'], 150);
    expect(coverage['start'], '2026-11-21T00:00:00.000');
  });
}
