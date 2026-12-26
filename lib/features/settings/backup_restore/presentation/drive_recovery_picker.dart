import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../domain/backup_record.dart';

class DriveRecoveryPicker extends StatelessWidget {
  DriveRecoveryPicker({super.key, required List<BackupRecord> records})
      : latest = BackupRecord.latest(records);
  final BackupRecord? latest;

  @override
  Widget build(BuildContext context) {
    final record = latest;
    if (record == null) {
      return AlertDialog(title: const Text('No Drive backup found'), actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close')),
      ]);
    }
    return _latest(context, record);
  }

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
                        'Only changes saved in this backup can be recovered. A local copy may be newer. Lotus ERP will check your verified account first.'),
                  ]))),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(context, record),
                child: const Text('Review latest backup')),
          ]);

  String _date(DateTime value) =>
      DateFormat('d MMM yyyy, h:mm:ss a').format(value.toLocal());
}
