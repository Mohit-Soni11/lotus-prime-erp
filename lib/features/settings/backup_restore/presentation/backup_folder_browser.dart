import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import '../data/backup_folder_catalog.dart';
import 'backup_workspace_theme.dart';

typedef _Folder = ({String label, int? customer, String? table});

class BackupFolderBrowser extends StatefulWidget {
  const BackupFolderBrowser(
      {super.key,
      required this.catalog,
      required this.created,
      required this.missing});
  final BackupFolderCatalog catalog;
  final DateTime created;
  final List<String> missing;
  @override
  State<BackupFolderBrowser> createState() => _BackupFolderBrowserState();
}

class _BackupFolderBrowserState extends State<BackupFolderBrowser> {
  final _path = <_Folder>[
    (label: 'Business records', customer: null, table: null)
  ];
  _Folder get folder => _path.last;
  final _search = TextEditingController();
  int _offset = 0;
  String _filter = '';
  late Future<Object> _data = _read();
  Future<Object> _read() {
    final table = folder.table;
    return table == null
        ? widget.catalog.folders(customer: folder.customer)
        : widget.catalog.page(table,
            customer: folder.customer, offset: _offset, search: _filter);
  }

  void _open([_Folder? next]) => setState(() {
        if (next == null) {
          _path.removeLast();
        } else {
          _path.add(next);
        }
        _search.clear();
        _offset = 0;
        _filter = '';
        _data = _read();
      });
  void _page(int offset, {String? filter}) => setState(() {
        _offset = offset;
        if (filter != null) _filter = filter;
        _data = _read();
      });

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 850, maxHeight: 670),
          child: Column(children: [
            ListTile(
                leading: _path.length == 1
                    ? const Icon(Icons.folder_copy_outlined)
                    : IconButton(
                        onPressed: _open,
                        tooltip: 'Back',
                        icon: const Icon(Icons.arrow_back)),
                title: Text(folder.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                    'Read only · ${DateFormat('d MMM yyyy, h:mm a').format(widget.created.toLocal())}'),
                trailing: IconButton(
                    icon: const Icon(Icons.close),
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context))),
            const Divider(height: 1),
            if (folder.table != null)
              Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: TextField(
                      controller: _search,
                      onSubmitted: (q) => _page(0, filter: q),
                      decoration: InputDecoration(
                          hintText: 'Search by name, number or ID',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: IconButton(
                              tooltip: 'Search',
                              icon: const Icon(Icons.arrow_forward),
                              onPressed: () =>
                                  _page(0, filter: _search.text))))),
            Expanded(
                child: FutureBuilder<Object>(
                    key: ObjectKey(_data),
                    future: _data,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const Center(
                            child: Text(
                                'This folder could not be read. The backup is unchanged.'));
                      }
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final data = snapshot.data!;
                      return data is FolderPage
                          ? _records(data)
                          : _folders(data as Map<String, List<String>>);
                    }))
          ])));

  Widget _folders(Map<String, List<String>> groups) {
    final id = folder.customer;
    final keys = groups.keys.toList()..sort();
    return ListView(padding: const EdgeInsets.all(14), children: [
      if (id == null && widget.missing.isNotEmpty)
        ExpansionTile(
            leading: const Icon(Icons.warning_amber,
                color: BackupWorkspaceTheme.amber),
            title: Text('${widget.missing.length} missing or unreadable files'),
            children: [
              for (final item in widget.missing.take(100))
                ListTile(title: SelectableText(p.basename(item)))
            ]),
      if (groups.containsKey('Customers'))
        ListTile(
            leading: const Icon(Icons.folder_shared_rounded,
                color: BackupWorkspaceTheme.amber),
            title: Text(id == null ? 'Customer accounts' : 'Customer profile'),
            subtitle: Text(id == null
                ? 'Open a customer to see their linked records'
                : 'Customer ID $id'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _open((
                  label: id == null ? 'Customer accounts' : 'Customer profile',
                  customer: id,
                  table: 'customers'
                ))),
      for (final module in keys.where((s) => s != 'Customers'))
        ExpansionTile(
            leading: const Icon(Icons.folder_rounded,
                color: BackupWorkspaceTheme.amber),
            title: Text(module),
            children: [
              for (final name in groups[module]!)
                ListTile(
                    contentPadding: const EdgeInsets.only(left: 46, right: 16),
                    leading: const Icon(Icons.table_rows_outlined),
                    title: Text(BackupFolderCatalog.title(name)),
                    onTap: () => _open((
                          label: BackupFolderCatalog.title(name),
                          customer: id,
                          table: name
                        )))
            ])
    ]);
  }

  Widget _records(FolderPage data) => Column(children: [
        Expanded(
            child: data.rows.isEmpty
                ? const Center(child: Text('No matching records'))
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: data.rows.length,
                    itemBuilder: (context, index) {
                      final row = data.rows[index];
                      final id = row['id'];
                      final label = const [
                        'name',
                        'company_name',
                        'ticket_no',
                        'bill_no',
                        'order_no',
                        'voucher_no',
                        'receipt_no',
                        'txn_id',
                        'item_name',
                        'sku',
                        'unit_code',
                        'customer_name',
                        'description'
                      ]
                          .map((key) => row[key])
                          .whereType<String>()
                          .where((s) => s.trim().isNotEmpty)
                          .firstOrNull;
                      final title =
                          label ?? 'Record ${id ?? (_offset + index + 1)}';
                      if (folder.table == 'customers' &&
                          folder.customer == null &&
                          id is int) {
                        return ListTile(
                            leading: const Icon(Icons.folder_shared_outlined,
                                color: BackupWorkspaceTheme.amber),
                            title: Text(title),
                            subtitle: Text('Customer #$id'),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => _open((
                                  label: '$title · #$id',
                                  customer: id,
                                  table: null
                                )));
                      }
                      return ExpansionTile(
                          title: Text(title,
                              maxLines: 2, overflow: TextOverflow.ellipsis),
                          subtitle: Text([
                            if (id != null) '#$id',
                            if (row['status'] != null) row['status'].toString(),
                            if (row['current_due'] != null)
                              'Due ₹${row['current_due']}'
                          ].join(' · ')),
                          children: [
                            for (final item in row.entries)
                              Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 6),
                                  child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                            flex: 2,
                                            child: Text(
                                                BackupFolderCatalog.title(
                                                    item.key),
                                                style: const TextStyle(
                                                    color: BackupWorkspaceTheme
                                                        .muted))),
                                        const SizedBox(width: 14),
                                        Expanded(
                                            flex: 3,
                                            child: SelectableText(
                                                item.value.toString()))
                                      ]))
                          ]);
                    })),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          IconButton(
              tooltip: 'Previous page',
              onPressed: _offset == 0
                  ? null
                  : () => _page(_offset - BackupFolderCatalog.pageSize),
              icon: const Icon(Icons.chevron_left)),
          Text('Page ${1 + _offset ~/ BackupFolderCatalog.pageSize}'),
          IconButton(
              tooltip: 'Next page',
              onPressed: data.more
                  ? () => _page(_offset + BackupFolderCatalog.pageSize)
                  : null,
              icon: const Icon(Icons.chevron_right))
        ])
      ]);
}
