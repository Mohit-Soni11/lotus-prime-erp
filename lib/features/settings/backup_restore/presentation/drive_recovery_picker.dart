import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../domain/backup_record.dart';

class DriveRecoveryPicker extends StatefulWidget {
  DriveRecoveryPicker(
      {super.key,
      required List<BackupRecord> records,
      this.latestFirst = false})
      : copies = List.of(records)
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  final List<BackupRecord> copies;
  final bool latestFirst;

  @override
  State<DriveRecoveryPicker> createState() => _DriveRecoveryPickerState();
}

class _DriveRecoveryPickerState extends State<DriveRecoveryPicker> {
  List<BackupRecord> get copies => widget.copies;
  bool _history = false;

  String _size(int bytes) => bytes < 1048576
      ? '${(bytes / 1024).ceil()} KB'
      : '${(bytes / 1048576).toStringAsFixed(1)} MB';

  Widget _latest(BuildContext context, BackupRecord record) => AlertDialog(
          icon: const Icon(Icons.cloud_done_outlined, size: 36),
          title: const Text('Business backup found'),
          content: SizedBox(
              width: 430,
              child: SingleChildScrollView(
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('Latest on Google Drive',
                        style: Theme.of(context).textTheme.labelLarge),
                    Text('${_date(record.createdAt)}  ·  ${_size(record.size)}',
                        style: Theme.of(context).textTheme.titleMedium),
                    const Divider(),
                    if (record.missingMediaCount > 0)
                      Text('Missing attachments · ${record.missingMediaCount}',
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error)),
                    const Text(
                        'Only changes saved in this backup can be recovered. A local copy may be newer. Use your enrolled mobile number or original recovery key to review the records.'),
                  ]))),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            if (copies.length > 1)
              TextButton(
                  onPressed: () => setState(() => _history = true),
                  child: const Text('Earlier copies')),
            FilledButton(
                onPressed: () => _select(context, record),
                child: const Text('Review latest backup')),
          ]);

  String _date(DateTime value) =>
      DateFormat('d MMM yyyy, h:mm:ss a').format(value.toLocal());

  Future<void> _select(BuildContext context, BackupRecord record) async {
    if (record.createdAt.isBefore(copies.first.createdAt)) {
      final useEarlier = await showDialog<bool>(
          context: context,
          builder: (dialog) => AlertDialog(
                title: const Text('Use an earlier backup?'),
                content: Text(
                    'This copy was saved on ${_date(record.createdAt)}. Drive has a newer copy from ${_date(copies.first.createdAt)}. Later payments and stock changes may be missing.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialog, true),
                      child: const Text('Use earlier copy')),
                  FilledButton(
                      onPressed: () => Navigator.pop(dialog, false),
                      child: const Text('Review backups')),
                ],
              ));
      if (useEarlier != true || !context.mounted) return;
    }
    Navigator.pop(context, record);
  }

  @override
  Widget build(BuildContext context) =>
      widget.latestFirst && !_history && copies.isNotEmpty
          ? _latest(context, copies.first)
          : AlertDialog(
              title: const Text('Choose a Drive backup'),
              content: SizedBox(
                  width: 480,
                  height: 360,
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                            'Sorted by backup time. A local backup still waiting to upload may be newer.'),
                        const SizedBox(height: 12),
                        Expanded(
                            child: ListView.builder(
                                itemCount: copies.length,
                                itemBuilder: (context, index) {
                                  final record = copies[index];
                                  final latest = !record.createdAt
                                      .isBefore(copies.first.createdAt);
                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: Icon(latest
                                        ? Icons.cloud_done_outlined
                                        : Icons.history),
                                    title: Text(_date(record.createdAt)),
                                    subtitle: Text([
                                      if (latest) 'Latest on Drive',
                                      _size(record.size),
                                      if (record.missingMediaCount > 0)
                                        'Missing attachments · ${record.missingMediaCount}'
                                    ].join('  ·  ')),
                                    onTap: () => _select(context, record),
                                  );
                                }))
                      ])),
              actions: [
                TextButton(
                    onPressed: _history
                        ? () => setState(() => _history = false)
                        : () => Navigator.pop(context),
                    child: Text(_history ? 'Back to latest' : 'Cancel'))
              ],
            );
}
