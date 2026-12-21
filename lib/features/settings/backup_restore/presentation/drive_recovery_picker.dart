import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../domain/backup_record.dart';

class DriveRecoveryPicker extends StatelessWidget {
  DriveRecoveryPicker({super.key, required List<BackupRecord> records})
      : copies = List.of(records)
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  final List<BackupRecord> copies;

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
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Choose a Drive backup'),
        content: SizedBox(
            width: 480,
            height: 360,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text(
                  'Sorted by backup time. A local backup still waiting to upload may be newer.'),
              const SizedBox(height: 12),
              Expanded(
                  child: ListView.builder(
                      itemCount: copies.length,
                      itemBuilder: (context, index) {
                        final record = copies[index];
                        final latest =
                            !record.createdAt.isBefore(copies.first.createdAt);
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(latest
                              ? Icons.cloud_done_outlined
                              : Icons.history),
                          title: Text(_date(record.createdAt)),
                          subtitle: Text([
                            if (latest) 'Latest on Drive',
                            '${(record.size / 1048576).toStringAsFixed(1)} MB',
                            if (record.missingMediaCount > 0)
                              'Missing attachments · ${record.missingMediaCount}'
                          ].join('  ·  ')),
                          onTap: () => _select(context, record),
                        );
                      }))
            ])),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'))
        ],
      );
}
