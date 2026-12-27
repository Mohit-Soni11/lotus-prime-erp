import 'dart:async';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import '../../../constants/app_routes.dart';
import '../../settings/backup_restore/application/backup_reminder.dart';

import '../data/notification_state_repository.dart';
import '../data/operational_alert_repository.dart';
import '../domain/notification_item.dart';

class NotificationCenterController {
  final AppDatabase db;
  NotificationCenterController(this.db, {this.reminder}) {
    reminder?.addListener(refresh);
  }
  final ValueListenable<BackupReminder?>? reminder;

  static NotificationItem backupItem(BackupReminder alert) {
    final hours = switch (alert.urgency) {
      BackupUrgency.reminder => 24,
      BackupUrgency.warning => 48,
      BackupUrgency.critical => 72,
    };
    return NotificationItem(
        id: 0,
        type: 'Backup',
        title: alert.first ? 'First backup due' : 'Backup due',
        desc: alert.first
            ? 'Your company has saved entries and no complete backup after $hours hours. Back up now.'
            : 'Your records have changed. Your last complete backup was at least $hours hours ago.',
        targetRole: 'owner',
        eventKey: 'business:backup',
        location: RoutePaths.settingsBackupRestore,
        isOperational: true,
        priority: 2 - alert.urgency.index,
        sourceRevision: alert.since.toUtc().toIso8601String());
  }

  final _controller = StreamController<List<NotificationItem>>.broadcast();
  Stream<List<NotificationItem>> get stream => _controller.stream;
  List<NotificationItem> _items = const [];
  StreamSubscription<void>? _changes;
  Timer? _clock;
  Timer? _pending;
  String? _role;
  int _generation = 0;

  Future<void> start(String role) {
    _role = role.trim().toLowerCase();
    _changes ??= OperationalAlertRepository(db).watchChanges().skip(1).listen(
      (_) {
        _pending ??= Timer(const Duration(milliseconds: 100), () {
          _pending = null;
          refresh();
        });
      },
      onError: (Object error) {
        if (!_controller.isClosed) _controller.addError(error);
      },
    );
    // Raw SQL stock and Day Book tables do not publish Drift updates.
    _clock ??= Timer.periodic(const Duration(minutes: 1), (_) => refresh());
    return refresh();
  }

  Future<void> refresh() async {
    final role = _role;
    if (role == null || _controller.isClosed) return;
    final generation = ++_generation;
    try {
      final messages = await db.customSelect(
        '''SELECT id, type, title, desc, role, is_read
        FROM notifications WHERE LOWER(role) IN (?, 'all') ORDER BY id DESC''',
        variables: [Variable.withString(role)],
      ).get();
      final operational =
          await OperationalAlertRepository(db).load(DateTime.now());
      final items = [
        if (role == 'owner' && reminder?.value != null)
          backupItem(reminder!.value!),
        for (var i = 0; i < operational.length; i++)
          NotificationItem(
              id: -i - 1,
              type: operational[i].category,
              title: operational[i].title,
              desc: operational[i].description,
              targetRole: 'all',
              eventKey: operational[i].key,
              routeId: operational[i].routeId,
              location: operational[i].location,
              billId: operational[i].billId,
              customerId: operational[i].customerId,
              loanId: operational[i].loanId,
              isOperational: true,
              priority: operational[i].priority,
              sourceRevision: operational[i].sourceRevision),
        for (final row in messages)
          NotificationItem(
              id: row.read<int>('id'),
              type: row.read<String>('type'),
              title: row.read<String>('title'),
              desc: row.read<String>('desc'),
              targetRole: row.read<String>('role'),
              isRead: row.read<int>('is_read') == 1),
      ];
      if (_controller.isClosed || generation != _generation) return;
      final visible = await NotificationStateRepository(db).apply(role, items);
      if (!_controller.isClosed && generation == _generation) {
        _items = visible;
        _controller.add(List.unmodifiable(visible));
      }
    } catch (error, stack) {
      if (!_controller.isClosed && generation == _generation) {
        _controller.addError(error, stack);
      }
    }
  }

  Future<void> markAllRead() => _acknowledge(_items);
  Future<void> markRead(NotificationItem item) => _acknowledge([item]);
  Future<void> _acknowledge(Iterable<NotificationItem> items) async {
    if (_role == null) return;
    await NotificationStateRepository(db).markRead(_role!, items);
    await refresh();
  }

  Future<void> clearMessages() async {
    if (_role == null) return;
    await NotificationStateRepository(db).clearMessages(_role!, _items);
    await refresh();
  }

  void dispose() {
    reminder?.removeListener(refresh);
    _generation++;
    _changes?.cancel();
    _clock?.cancel();
    _pending?.cancel();
    _controller.close();
  }
}
