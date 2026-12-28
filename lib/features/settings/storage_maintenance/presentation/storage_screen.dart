import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/storage/app_temporary_files.dart';
import '../../../../core/storage/cache_maintenance.dart';
import '../../../../ui/shared/lotus_module_app_bar.dart';
import '../../../../ui/shared/system_status_badge.dart';
import '../../backup_restore/application/backup_runtime.dart';
import '../../backup_restore/presentation/backup_restore_screen.dart';
import '../../backup_restore/presentation/backup_workspace_status.dart';
import '../../backup_restore/presentation/backup_workspace_theme.dart';
import '../data/storage_inspector.dart';

part 'storage_overview.dart';

typedef _Colors = BackupWorkspaceTheme;

const _label =
    TextStyle(color: Colors.black, fontSize: 15, fontWeight: FontWeight.w700);
const _safety =
    'Saved customer records, photos, invoices and backups are kept.';

String _size(int bytes) {
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1048576) return '${(bytes / 1024).toStringAsFixed(1)} KB';
  if (bytes < 1073741824) return '${(bytes / 1048576).toStringAsFixed(1)} MB';
  return '${(bytes / 1073741824).toStringAsFixed(2)} GB';
}

class StorageScreen extends StatefulWidget {
  const StorageScreen({super.key, this.inspector});
  final StorageInspector? inspector;
  @override
  State<StorageScreen> createState() => _StorageScreenState();
}

class _StorageScreenState extends State<StorageScreen> {
  late StorageInspector _inspector;
  StorageSummary? _summary;
  DateTime? _checkedAt;
  bool _working = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh({int? days, bool clean = false}) async {
    if (_working || !mounted) return;
    setState(() {
      _working = true;
      _error = null;
    });
    try {
      _inspector = widget.inspector ??
          StorageInspector(await BackupRuntime.instance.coordinator(),
              CacheMaintenance.instance);
      if (!mounted) return;
      final backup = _inspector.backup;
      if (clean || days != null) {
        await backup.requireOwner();
        if (!mounted) return;
        _inspector.checkAvailable();
      }
      if (days != null) await _inspector.cache.setDays(days);
      final result = clean ? await _inspector.cache.clean() : null;
      final summary = await _inspector.inspect(onLocalReady: (local) {
        if (!mounted) return;
        setState(() {
          _summary = local;
          _checkedAt = DateTime.now();
        });
      });
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _checkedAt = DateTime.now();
      });
      if (result != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content:
                Text('Cleared ${_size(result.removed)} of temporary copies.')));
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _summary = null;
        _error = error is StateError
            ? error.message
            : 'Storage check failed. Check folder access and try again.';
      });
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _clean() async {
    final summary = _summary!;
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialog) => Theme(
            data: BackupWorkspaceTheme.of(context),
            child: AlertDialog(
                scrollable: true,
                title: const Text('Clear temporary copies?'),
                content: Text(
                    'Remove up to ${_size(summary.cache.eligible)} of temporary PDF, photo edit and download copies older than ${summary.days == 1 ? '1 day' : '${summary.days} days'}?\n\n$_safety'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialog),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(dialog, true),
                      child: const Text('Clear copies')),
                ])));
    if (confirmed == true && mounted) await _refresh(clean: true);
  }

  Future<void> _manage() async {
    await Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (page) => BackupRestoreScreen(
            controller: _inspector.backup, onBack: () => Navigator.pop(page))));
    if (mounted) await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    final status =
        _error != null ? SystemStatus.unavailable : SystemStatus.online;
    final settings = summary == null ? null : _inspector.backup.settings;
    return Theme(
      data: BackupWorkspaceTheme.of(context),
      child: Scaffold(
        appBar: LotusModuleAppBar(
          title: 'STORAGE & MAINTENANCE',
          icon: Icons.storage_rounded,
          onBack: () => Navigator.of(context).maybePop(),
          status: status,
        ),
        body: Column(children: [
          if (_error != null)
            Expanded(
                child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: BackupWorkspaceNotice(
                message: _error!,
                error: true,
                action: _refresh,
                actionLabel: 'Try again',
              ),
            ))
          else
            Expanded(
                child: StorageOverview(
              summary: summary,
              checkedAt: _checkedAt,
              working: _working,
              onRefresh: _refresh,
              onClean: _clean,
              onManage: _manage,
              onDays: (days) => _refresh(days: days),
              schedule: settings?.schedule.frequency.name ?? '',
              folder: settings?.localFolder ?? '',
            )),
        ]),
      ),
    );
  }
}
