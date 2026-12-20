import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:intl/intl.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/finance/ledger/data/finance_day_closure_repository.dart';
import 'package:lotus_erp/features/finance/ledger/data/finance_session_closure_repository.dart';
import 'package:lotus_erp/repositories/reports/day_book_balance_verification_repository.dart';
import 'package:lotus_erp/models/setting/metal_rate/metal_rate_model.dart';

/// Records business dates opened by this installation. A counter-session close
/// ends one signed-in session; only legacy/finalised finance-day closures lock
/// a historical date permanently.
class BusinessDayRepository {
  factory BusinessDayRepository.standard() =>
      BusinessDayRepository(AppDatabase());

  final AppDatabase db;
  const BusinessDayRepository(this.db);

  static String key(DateTime day) => DateFormat('yyyyMMdd').format(day);
  static DateTime date(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  Future<DateTime> activeDay(DateTime now) async {
    final pending = await pendingDays(now);
    return pending.isEmpty ? date(now) : pending.first;
  }

  Future<void> _recordToday(DateTime now) async {
    await db
        .customStatement('''CREATE TABLE IF NOT EXISTS business_day_sessions (
      day_key TEXT PRIMARY KEY,
      day_date TEXT NOT NULL,
      opened_at INTEGER NOT NULL
    )''');
    await FinanceSessionClosureRepository(db).sessionCount(date(now));
    await db.transaction(() async {
      final today = date(now);
      if (!await isClosed(today)) {
        await db.customStatement('''INSERT OR IGNORE INTO business_day_sessions
          (day_key, day_date, opened_at) VALUES (?, ?, ?)''',
            [key(today), today.toIso8601String(), now.millisecondsSinceEpoch]);
        await db.customStatement('''
          UPDATE business_day_sessions
          SET opened_at = ?
          WHERE day_key = ?
            AND opened_at <= (
              SELECT MAX(closed_at) FROM finance_session_closures
              WHERE day_key = ?
            )
            AND ? > (
              SELECT MAX(closed_at) FROM finance_session_closures
              WHERE day_key = ?
            )
        ''', [
          now.millisecondsSinceEpoch,
          key(today),
          key(today),
          now.millisecondsSinceEpoch,
          key(today),
        ]);
      }
    });
  }

  Future<List<DateTime>> pendingDays(DateTime now) async {
    await _recordToday(now);
    final today = date(now);
    return await isClosed(today) ? const [] : [today];
  }

  /// The first opened date since the last completed counter closing.
  Future<DateTime> closingPeriodStart(DateTime now) async {
    await _recordToday(now);
    final row = await db.customSelect('''
      SELECT MIN(s.day_date) AS first_day FROM business_day_sessions s
      WHERE s.day_key <= ?
        AND NOT EXISTS (
          SELECT 1 FROM finance_session_closures c
          WHERE c.day_key = s.day_key
            AND c.closed_at >= s.opened_at
        )
        AND NOT EXISTS (
          SELECT 1 FROM finance_day_closures c
          WHERE c.day_key = s.day_key
        )
    ''', variables: [Variable.withString(key(now))]).getSingle();
    final first = row.readNullable<String>('first_day');
    return first == null ? date(now) : date(DateTime.parse(first));
  }

  /// A verified closing settles the open interval in one operation.
  Future<void> completeClosingPeriod(DateTime day) async {
    await db.transaction(() async {
      await db.customStatement(
        'DELETE FROM business_day_sessions WHERE day_key <= ?',
        [key(day)],
      );
      final requestsTable = await db.customSelect('''
        SELECT 1 FROM sqlite_master
        WHERE type = 'table' AND name = 'business_day_exit_requests'
      ''').getSingleOrNull();
      if (requestsTable != null) {
        await db.customStatement(
          'DELETE FROM business_day_exit_requests WHERE day_key <= ?',
          [key(day)],
        );
      }
    });
  }

  Future<bool> isClosed(DateTime day) =>
      FinanceDayClosureRepository(db).isClosed(day);

  /// A version lets the exit flow prove that the close action which it opened
  /// produced new evidence, rather than trusting a previously saved snapshot.
  Future<int> closingVersion(DateTime day) async {
    final legacyClosed = await isClosed(day);
    final sessions =
        await FinanceSessionClosureRepository(db).sessionCount(day);
    return sessions + (legacyClosed ? 1 : 0);
  }

  Future<bool> hasSessionClose(DateTime day) =>
      FinanceSessionClosureRepository(db).hasSessionClose(day);

  Future<bool> openingVerified(DateTime day) async =>
      await DayBookBalanceVerificationRepository(db).fetch(day) != null;

  Future<void> requestClosing(DateTime day) async {
    await db.customStatement(
        '''CREATE TABLE IF NOT EXISTS business_day_exit_requests (
      day_key TEXT PRIMARY KEY,
      requested_at INTEGER NOT NULL
    )''');
    await db.customStatement('''INSERT OR IGNORE INTO business_day_exit_requests
      (day_key, requested_at) VALUES (?, ?)''',
        [key(day), DateTime.now().millisecondsSinceEpoch]);
  }

  Future<bool> closingRequested(DateTime day) async {
    final table = await db
        .customSelect(
            "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'business_day_exit_requests'")
        .getSingleOrNull();
    if (table == null) return false;
    return await db.customSelect(
          'SELECT 1 FROM business_day_exit_requests WHERE day_key = ?',
          variables: [Variable.withString(key(day))],
        ).getSingleOrNull() !=
        null;
  }

  Future<void> completeClosingRequest(DateTime day) async {
    final table = await db
        .customSelect(
            "SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = 'business_day_exit_requests'")
        .getSingleOrNull();
    if (table == null) return;
    await db.customStatement(
      'DELETE FROM business_day_exit_requests WHERE day_key = ?',
      [key(day)],
    );
  }

  Future<List<String>> pendingRateMetals(DateTime day) async {
    final start = date(day);
    final end = DateTime(start.year, start.month, start.day + 1);
    // Gold and Silver are the daily counter metals. Other metals become
    // required when the shop has stock or has explicitly maintained a rate.
    final metals = {'gold', 'silver'};
    final configured = await db.customSelect('''
      SELECT DISTINCT LOWER(TRIM(metal_type)) AS metal FROM stock_items
      WHERE is_active = 1
      UNION SELECT metal_key AS metal FROM metal_rate_revisions
      WHERE COALESCE(change_reason, '') NOT IN
        ('Migrated to rate ledger', 'Restored default profile')
    ''').get();
    for (final row in configured) {
      final metal = row.read<String>('metal');
      if (const {'gold', 'silver', 'diamond', 'platinum'}.contains(metal)) {
        metals.add(metal);
      }
    }
    final saved = await db.customSelect('''
      SELECT metal_key, profile_json, change_reason FROM metal_rate_revisions
      WHERE effective_at >= ? AND effective_at < ?
      ORDER BY effective_at DESC, revision DESC
    ''', variables: [
      Variable.withDateTime(start),
      Variable.withDateTime(end),
    ]).get();
    final seen = <String>{};
    final confirmed = <String>{};
    for (final row in saved) {
      final metal = row.read<String>('metal_key');
      if (!seen.add(metal)) continue;
      if (const {'Migrated to rate ledger', 'Restored default profile'}
          .contains(row.readNullable<String>('change_reason'))) {
        continue;
      }
      try {
        final profile = MetalRateProfile.fromJson(
          Map<String, dynamic>.from(
              jsonDecode(row.read<String>('profile_json')) as Map),
        );
        if (profile.primaryShopRatePer10g.isFinite &&
            profile.primaryShopRatePer10g > 0) {
          confirmed.add(metal);
        }
      } on FormatException {
        // An unreadable profile cannot confirm a usable daily counter rate.
      }
    }
    return metals.difference(confirmed).toList()..sort();
  }
}
