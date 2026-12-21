import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/storage/app_temporary_files.dart';
import '../../../../core/storage/cache_maintenance.dart';
import '../../backup_restore/application/backup_runtime.dart';
import '../../backup_restore/presentation/backup_restore_screen.dart';
import '../../backup_restore/presentation/backup_workspace_theme.dart';
import '../data/storage_inspector.dart';

typedef _Colors = BackupWorkspaceTheme;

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
      await backup.requireOwner();
      if (backup.busy || backup.restorePending) {
        throw StateError(
            'Please finish the backup or restore before checking storage.');
      }
      if (days != null) await _inspector.cache.setDays(days);
      final result = clean ? await _inspector.cache.clean() : null;
      final summary = await _inspector.inspect();
      if (!mounted) return;
      setState(() => _summary = summary);
      if (result != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content:
                Text('Cleared ${_size(result.removed)} of expired files.')));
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
        builder: (dialog) => AlertDialog(
                title: const Text('Clear expired files?'),
                content: Text(
                    'Up to ${_size(summary.cache.eligible)} of temporary copies can be removed. Business records and saved backups will be kept.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialog),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () => Navigator.pop(dialog, true),
                      child: const Text('Clear files')),
                ]));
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
    return Theme(
        data: BackupWorkspaceTheme.of(context),
        child: Scaffold(
            appBar: AppBar(
                title: const Text('Storage & Maintenance',
                    overflow: TextOverflow.ellipsis),
                actions: [
                  IconButton(
                      tooltip: 'Refresh checks',
                      onPressed: _working ? null : _refresh,
                      icon: const Icon(Icons.refresh))
                ]),
            body: Column(children: [
              if (_working) const LinearProgressIndicator(),
              if (_error != null)
                Expanded(
                    child: Center(
                        child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(_error!),
                                  const SizedBox(height: 12),
                                  FilledButton(
                                      onPressed: _working ? null : _refresh,
                                      child: const Text('Try again'))
                                ])))),
              if (summary != null)
                Expanded(
                    child: AbsorbPointer(
                        absorbing: _working,
                        child: StorageOverview(
                            summary: summary,
                            onClean: _clean,
                            onManage: _manage,
                            onDays: (days) => _refresh(days: days),
                            schedule: _inspector
                                .backup.settings!.schedule.frequency.name,
                            folder: _inspector.backup.settings!.localFolder))),
            ])));
  }
}

class StorageOverview extends StatelessWidget {
  const StorageOverview(
      {super.key,
      required this.summary,
      required this.schedule,
      required this.folder,
      required this.onClean,
      required this.onManage,
      required this.onDays});
  final StorageSummary summary;
  final String schedule;
  final String folder;
  final VoidCallback onClean, onManage;
  final ValueChanged<int> onDays;

  @override
  Widget build(BuildContext context) {
    final cache = summary.cache;
    final record = summary.archive;
    final text = Theme.of(context).textTheme;
    return SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
            child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _panel(context, Icons.storage_rounded, 'Database health',
                          _size(summary.bytes), [
                        for (final db in summary.databases.entries)
                          _row(context, db.key, db.value,
                              ok: db.value == 'Checks passed'),
                        Text(
                            'Read-only checks cover database structure and linked records.',
                            style: text.bodySmall),
                      ]),
                      _panel(context, Icons.shield_outlined,
                          'Backup protection', _size(summary.backupBytes), [
                        _row(context, 'Backup schedule',
                            toBeginningOfSentenceCase(schedule)),
                        _row(
                            context,
                            'Latest local copy',
                            record == null
                                ? 'No copy recorded'
                                : DateFormat('d MMM yyyy, h:mm a')
                                    .format(record.createdAt.toLocal())),
                        if (record != null)
                          _row(
                              context,
                              'File checksum',
                              summary.archiveMatches == true
                                  ? 'Matches'
                                  : 'Missing or changed',
                              ok: summary.archiveMatches == true),
                        if ((record?.missingMediaCount ?? 0) > 0)
                          _row(context, 'Missing media',
                              '${record!.missingMediaCount} files',
                              ok: false),
                        SelectableText(folder, style: text.bodySmall),
                        const SizedBox(height: 8),
                        Text(
                            'Size includes catalogued local copies. Keep a verified copy on another device or in Google Drive.',
                            style: text.bodySmall),
                        const SizedBox(height: 12),
                        Align(
                            alignment: Alignment.centerLeft,
                            child: OutlinedButton(
                                onPressed: onManage,
                                child: const Text('Manage backups'))),
                      ]),
                      _panel(
                          context,
                          Icons.cleaning_services_outlined,
                          'Temporary files',
                          _size(
                              cache.bytes.values.fold<int>(0, (a, b) => a + b)),
                          [
                            for (final item in const {
                              AppTemporaryFiles.shares: 'Shared PDFs',
                              AppTemporaryFiles.imageEdits: 'Photo edits',
                              AppTemporaryFiles.cloudDownloads:
                                  'Cloud downloads'
                            }.entries)
                              _row(context, item.value,
                                  _size(cache.bytes[item.key] ?? 0)),
                            const Divider(),
                            Text(
                                'Automatic cleanup runs at startup and every six hours while Lotus ERP is open.',
                                style: text.bodySmall),
                            if (cache.skipped > 0)
                              Text(
                                  '${cache.skipped} unrecognized or busy folders skipped.',
                                  style: text.bodySmall),
                            const SizedBox(height: 12),
                            Wrap(
                                spacing: 16,
                                runSpacing: 10,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  DropdownButton<int>(
                                      value: summary.days,
                                      items: [
                                        for (final d
                                            in CacheMaintenance.choices)
                                          DropdownMenuItem(
                                              value: d,
                                              child: Text(d == 1
                                                  ? 'Keep for 1 day'
                                                  : 'Keep for $d days')),
                                      ],
                                      onChanged: (d) {
                                        if (d != null && d != summary.days) {
                                          onDays(d);
                                        }
                                      }),
                                  FilledButton.icon(
                                      onPressed:
                                          cache.eligible > 0 ? onClean : null,
                                      icon: const Icon(Icons.delete_outline),
                                      label: Text(
                                          'Clear expired files (${_size(cache.eligible)})')),
                                ]),
                          ]),
                    ]))));
  }

  Widget _panel(BuildContext context, IconData icon, String label, String size,
          List<Widget> children) =>
      Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
              color: _Colors.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _Colors.border)),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Icon(icon, color: _Colors.navy),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(label,
                      style: Theme.of(context).textTheme.titleMedium)),
              Text(size, style: Theme.of(context).textTheme.labelLarge)
            ]),
            const Divider(height: 28),
            ...children,
          ]));

  Widget _row(BuildContext context, String name, String value, {bool? ok}) =>
      Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(children: [
            Expanded(child: Text(name)),
            const SizedBox(width: 8),
            Flexible(
                child: Align(
                    alignment: Alignment.centerRight,
                    child: Text(value,
                        textAlign: TextAlign.end,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: ok == null
                                ? _Colors.ink
                                : ok
                                    ? _Colors.green
                                    : _Colors.amber)))),
          ]));
}
