part of 'storage_screen.dart';

class StorageOverview extends StatelessWidget {
  const StorageOverview({
    super.key,
    required this.summary,
    required this.schedule,
    required this.folder,
    required this.onClean,
    required this.onManage,
    required this.onDays,
    this.onRefresh,
    this.checkedAt,
    this.working = false,
  });
  final StorageSummary? summary;
  final DateTime? checkedAt;
  final String schedule;
  final String folder;
  final VoidCallback onClean, onManage;
  final VoidCallback? onRefresh;
  final ValueChanged<int> onDays;
  final bool working;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
        builder: (context, constraints) =>
            _content(context, constraints.maxWidth));
  }

  Widget _content(BuildContext context, double width) {
    final data = summary;
    final wide =
        width >= 980 && MediaQuery.textScalerOf(context).scale(14) <= 18;
    final database = _databases(context);
    final backup = _backup(context);
    return SingleChildScrollView(
      padding: EdgeInsets.all(width < 600 ? 16 : 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        BackupSummaryBar(
          title: 'Storage overview',
          icon: Icons.dns_outlined,
          details: [
            BackupSummaryDetail(
                icon: Icons.storage_rounded,
                label: 'Databases',
                style: _label,
                value: data == null ? '—' : _size(data.bytes)),
            BackupSummaryDetail(
                icon: Icons.folder_copy_outlined,
                label: 'Local backups',
                style: _label,
                value: data == null ? '—' : _size(data.backupBytes)),
          ],
          action: FilledButton.icon(
            onPressed: working ? null : onRefresh,
            icon: working && data != null
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: _Colors.amber))
                : const Icon(Icons.refresh_rounded, size: 23),
            label: const Text('Refresh checks'),
            style: FilledButton.styleFrom(
                textStyle:
                    Theme.of(context).textTheme.labelLarge!.merge(_label),
                foregroundColor: Colors.black,
                padding:
                    const EdgeInsets.symmetric(horizontal: 26, vertical: 18)),
          ),
        ),
        const SizedBox(height: 20),
        if (wide)
          IntrinsicHeight(
            child:
                Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: database),
              const SizedBox(width: 16),
              Expanded(child: backup),
            ]),
          )
        else ...[database, const SizedBox(height: 20), backup],
        const SizedBox(height: 20),
        _temporary(context, wide),
      ]),
    );
  }

  Widget _databases(BuildContext context) {
    final data = summary;
    return BackupPanel(
      title: 'Database health',
      icon: Icons.fact_check_outlined,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (data == null)
          for (final label in ['Business database', 'Shop database'])
            Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _surface(_detail(context, label, '—')))
        else if (data.databases.isEmpty)
          const Text('No databases available to check.', style: _label)
        else
          for (final db in data.databases.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _surface(_detail(context, db.key, db.value,
                  ok: db.value == 'Checks passed')),
            ),
        const Divider(height: 24),
        Row(children: [
          const Icon(Icons.history_rounded, size: 18, color: _Colors.amber),
          const SizedBox(width: 8),
          Expanded(
              child: Text(
                  checkedAt == null
                      ? 'Last checked · —'
                      : 'Last checked · ${DateFormat('d MMM yyyy, h:mm:ss a').format(checkedAt!.toLocal())}',
                  style: _label)),
        ]),
      ]),
    );
  }

  Widget _backup(BuildContext context) {
    final data = summary;
    final record = data?.archive;
    final frequency = switch (schedule) {
      '' => '—',
      'quarterHourly' => 'Every 15 minutes',
      'halfHourly' => 'Every 30 minutes',
      _ => toBeginningOfSentenceCase(schedule),
    };
    return BackupPanel(
      title: 'Backup protection',
      icon: Icons.shield_outlined,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _detail(context, 'Backup schedule', frequency),
        _detail(
            context,
            'Latest local copy',
            data == null
                ? '—'
                : record == null
                    ? 'No copy recorded'
                    : DateFormat('d MMM yyyy, h:mm a')
                        .format(record.createdAt.toLocal())),
        if (data == null || record != null)
          _detail(
              context,
              'File checksum',
              switch (data?.archiveMatches) {
                null => data == null ? '—' : 'Verifying…',
                true => 'Matches',
                false => 'Missing or changed',
              },
              ok: data?.archiveMatches),
        if ((record?.missingMediaCount ?? 0) > 0)
          _detail(
              context,
              'Missing media',
              record!.missingMediaCount == 1
                  ? '1 file'
                  : '${record.missingMediaCount} files',
              ok: false),
        const SizedBox(height: 8),
        _surface(Row(children: [
          const Icon(Icons.folder_outlined, color: _Colors.amber, size: 20),
          const SizedBox(width: 10),
          Expanded(
              child: SelectableText(
                  data == null
                      ? '—'
                      : folder.isEmpty
                          ? 'No backup folder selected'
                          : folder,
                  style: _label)),
        ])),
        const SizedBox(height: 12),
        Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: working ? null : onManage,
              style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.black,
                  textStyle:
                      Theme.of(context).textTheme.labelLarge!.merge(_label)),
              icon: const Icon(Icons.backup_outlined, size: 18),
              label: const Text('Manage backups'),
            )),
      ]),
    );
  }

  Widget _temporary(BuildContext context, bool wide) {
    final cache = summary?.cache;
    final total = cache?.bytes.values.fold<int>(0, (sum, bytes) => sum + bytes);
    final categories = [
      for (final (key, label, icon) in const [
        (AppTemporaryFiles.shares, 'PDF copies', Icons.picture_as_pdf_outlined),
        (
          AppTemporaryFiles.imageEdits,
          'Photo edit copies',
          Icons.photo_outlined
        ),
        (
          AppTemporaryFiles.cloudDownloads,
          'Download copies',
          Icons.cloud_download_outlined
        ),
      ])
        _surface(Row(children: [
          Icon(icon, color: _Colors.amber, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(label, style: _label)),
          const SizedBox(width: 8),
          Text(cache == null ? '—' : _size(cache.bytes[key] ?? 0),
              style: _label),
        ])),
    ];
    return BackupPanel(
      title: 'Temporary files',
      icon: Icons.cleaning_services_outlined,
      trailing: Text(total == null ? '—' : _size(total), style: _label),
      inlineAction: MediaQuery.sizeOf(context).width >= 540,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (wide)
          Row(
              spacing: 14,
              children: [for (final item in categories) Expanded(child: item)])
        else
          Column(spacing: 8, children: categories),
        const SizedBox(height: 16),
        const Row(children: [
          Icon(Icons.shield_outlined, size: 20, color: _Colors.amber),
          SizedBox(width: 8),
          Expanded(child: Text(_safety, style: _label)),
        ]),
        if (cache != null && cache.skipped > 0)
          Text('${cache.skipped} unrecognized or busy folders skipped.',
              style: const TextStyle(color: _Colors.amber)),
        const SizedBox(height: 14),
        Wrap(
            spacing: 16,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                  width: 222,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                        labelText: 'Automatic cleanup',
                        labelStyle: _label,
                        floatingLabelStyle: _label,
                        floatingLabelBehavior: FloatingLabelBehavior.always,
                        isDense: true),
                    child: DropdownButtonHideUnderline(
                        child: DropdownButton<int>(
                      value: summary?.days,
                      hint: const Text('—'),
                      isExpanded: true,
                      isDense: true,
                      style:
                          Theme.of(context).textTheme.labelLarge!.merge(_label),
                      items: [
                        for (final d in CacheMaintenance.choices)
                          DropdownMenuItem(
                              value: d,
                              child: Text(d == 1
                                  ? 'Keep for 1 day'
                                  : 'Keep for $d days')),
                      ],
                      onChanged: working || cache == null
                          ? null
                          : (d) {
                              if (d != null && d != summary?.days) onDays(d);
                            },
                    )),
                  )),
              FilledButton.icon(
                onPressed: !working && cache != null && cache.eligible > 0
                    ? onClean
                    : null,
                style: FilledButton.styleFrom(
                    textStyle:
                        Theme.of(context).textTheme.labelLarge!.merge(_label),
                    foregroundColor: Colors.black,
                    disabledForegroundColor: Colors.black87),
                icon: const Icon(Icons.cleaning_services_outlined),
                label: Text(cache == null
                    ? 'Clear temporary copies'
                    : 'Clear temporary copies (${_size(cache.eligible)})'),
              ),
            ]),
      ]),
    );
  }

  Widget _surface(Widget child) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
            color: _Colors.surfaceLow,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _Colors.border)),
        child: child,
      );

  Widget _detail(BuildContext context, String label, String value, {bool? ok}) {
    final color = switch (ok) {
      true => _Colors.green,
      false => _Colors.amber,
      null => _Colors.ink
    };
    final key = Text(label, style: _label);
    final status = Row(mainAxisSize: MainAxisSize.min, children: [
      if (ok != null) ...[
        Icon(
            ok
                ? Icons.check_circle_outline_rounded
                : Icons.info_outline_rounded,
            size: 18,
            color: color),
        const SizedBox(width: 6),
      ],
      Flexible(child: Text(value, style: _label)),
    ]);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: MediaQuery.sizeOf(context).width < 620
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [key, status])
          : Row(children: [
              Expanded(child: key),
              const SizedBox(width: 12),
              Expanded(
                  child: Align(alignment: Alignment.centerRight, child: status))
            ]),
    );
  }
}
