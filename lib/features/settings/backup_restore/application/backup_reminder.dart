import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

import '../data/backup_file_safety.dart';
import '../data/backup_movement.dart';
import '../data/backup_store.dart';
import 'backup_coordinator.dart';
import 'backup_isolate_jobs.dart';

enum BackupUrgency { reminder, warning, critical }

typedef BackupReminder = ({DateTime since, BackupUrgency urgency, bool first});

/// Owned by the existing backup scheduler. No network calls or separate timers.
class BackupReminderMonitor extends ValueNotifier<BackupReminder?> {
  BackupReminderMonitor() : super(null);

  int _revision = 0;
  bool _checking = false;
  String? _stamp;
  String? _snapshot;
  bool? _changed;
  DateTime? _lastScan;

  String? _completeId;

  void observeCatalog(BackupCoordinator c) {
    final latestId =
        c.records.where((r) => r.missingMediaCount == 0).firstOrNull?.id;
    if (latestId == _completeId) return;
    _completeId = latestId;
    reset();
  }

  void reset() {
    ++_revision;
    _stamp = null;
    _snapshot = null;
    _changed = null;
    _lastScan = null;
    value = null;
  }

  static BackupUrgency? urgency(DateTime since, DateTime now) =>
      switch (now.difference(since).inHours) {
        >= 72 => BackupUrgency.critical,
        >= 48 => BackupUrgency.warning,
        >= 24 => BackupUrgency.reminder,
        _ => null,
      };

  Future<void> check(BackupCoordinator c, DateTime now,
      {DateTime? companyCreated, bool refresh = false}) async {
    if (_checking || c.busy || !c.initialized || c.restorePending) return;
    observeCatalog(c);
    final revision = _revision;
    _checking = true;
    try {
      // A local, verified pending upload counts. Sync receipts and failed
      // or partial backups never reset the reminder clock.
      final record =
          c.records.where((r) => r.missingMediaCount == 0).firstOrNull;
      final restored = c.settings?.restoredFrom;
      final first = record == null && restored == null;
      final since = record?.createdAt ?? restored ?? companyCreated;
      if (since == null) return;
      final level = urgency(since, now);
      final id = record?.id ??
          '${first ? "new" : "restored"}-${since.toUtc().toIso8601String()}';
      if (level == null) {
        value = null;
        if (record != null || first) return;
      }
      // Avoid opening and hashing an unchanged database every minute.
      // External attachments outside managed folders need a periodic rescan.
      final stamp = await BackupMovement.stamp(c.locations, c.preferences);
      if (revision != _revision) return;
      if (refresh ||
          _snapshot != id ||
          _stamp != stamp ||
          _changed == null ||
          _lastScan == null ||
          now.isBefore(_lastScan!) ||
          now.difference(_lastScan!) >= const Duration(minutes: 15)) {
        bool? changed;
        if (first) {
          final path =
              c.locations.resources.singleWhere((r) => r.id == 'business').path;
          changed = await _hasEntries(path);
        } else {
          final prefs = await c.preferences.read();
          final key = await c.keyProvider?.call();
          if (record == null) {
            changed = await _restoredChanged(
                BackupJobLocations(c.locations), id, prefs, key);
          } else {
            // Compare against the catalog's verified contents. A missing
            // archive or unavailable key alone must not cause a movement alert.
            final matches = await Isolate.run(CheckLogoutBackupJob(
                    c.locations, record, prefs,
                    key: key, trustDrive: true)
                .matches);
            if (matches != null) changed = !matches;
          }
        }
        if (revision != _revision ||
            c.busy ||
            c.restorePending ||
            changed == null) {
          return;
        }
        _snapshot = id;
        _stamp = stamp;
        _lastScan = now;
        _changed = changed;
      }
      if (revision == _revision) {
        value = level != null && _changed == true
            ? (since: since, urgency: level, first: first)
            : null;
      }
    } catch (_) {
      // Leave the previous status intact. Retry on the next scheduler tick.
    } finally {
      _checking = false;
    }
  }

  @override
  void dispose() {
    ++_revision;
    super.dispose();
  }

  // An empty new company has no archive to compare against. Check saved
  // transactions and master records, excluding setup and notification rows.
  static Future<bool> _hasEntries(String path) => Isolate.run(() {
        final db = sqlite3.open(path, mode: OpenMode.readOnly);
        try {
          db.execute('PRAGMA trusted_schema=OFF');
          final tables = db
              .select("SELECT name FROM sqlite_master WHERE type='table'")
              .map((row) => row['name'])
              .toSet();
          return const [
            'bills',
            'sales_orders',
            'order_advances',
            'return_vouchers',
            'customers',
            'suppliers',
            'cash_transactions',
            'bank_transactions',
            'girvi_loans',
            'girvi_payments',
            'stock_items',
            'stock_movements',
            'stock_item_units',
            'gold_stock_receipts',
            'purchases',
            'purchase_vouchers',
            'finance_session_closures',
            'finance_day_closures',
            'loans',
            'daily_rates',
            'metal_rate_revisions',
            'customer_metal_purchases',
          ].any((name) =>
              tables.contains(name) &&
              db.select('SELECT 1 FROM "$name" LIMIT 1').isNotEmpty);
        } finally {
          db.dispose();
        }
      });

  // On a restored PC paths may have changed. Remember the first local
  // fingerprint so restored records alone do not trigger a new reminder.
  static Future<bool> _restoredChanged(BackupJobLocations job, String id,
          Map<String, Object> prefs, String? key) =>
      Isolate.run(() async {
        final locations = job.materialize();
        final file =
            File(p.join(locations.root.path, 'restored-reminder.json'));
        await requireNoLinks(file.path);
        final movement = BackupMovement(locations, key ?? 'local');
        if (await file.exists()) {
          final saved = jsonDecode(await file.readAsString());
          if (saved is Map &&
              saved['id'] == id &&
              saved['movement'] is String) {
            final baseline = saved['movement'] as String;
            return !await movement.matchesCurrent(baseline, prefs);
          }
        }
        await requireNoLinks('${file.path}.pending');
        final current = await movement.current(prefs);
        await writeBackupJson(file, {'id': id, 'movement': current});
        return false;
      });
}
