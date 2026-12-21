import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../constants/app_routes.dart';
import '../../constants/enums.dart';
import '../../models/dashboard/search_result.dart';
import '../../theme/lotus_tokens.dart';
import '../layout/sidebar/sidebar_menu.dart';
import '../settings/settings_dashboard/data/settings_data.dart';

typedef RecordSearch = Future<List<SearchResult>> Function(
    String query, SearchScope scope);

class WorkspaceSearch extends StatefulWidget {
  const WorkspaceSearch({super.key, required this.search});
  final RecordSearch search;
  static Future<SearchResult?> open(
          BuildContext context, RecordSearch search) =>
      showDialog<SearchResult>(
          context: context, builder: (_) => WorkspaceSearch(search: search));

  @override
  State<WorkspaceSearch> createState() => _WorkspaceSearchState();
}

class _WorkspaceSearchState extends State<WorkspaceSearch> {
  final _field = TextEditingController();
  final _focus = FocusNode();
  final _scroll = ScrollController();
  Timer? _pending;
  int _generation = 0;
  int _highlight = 0;
  SearchScope _scope = SearchScope.all;
  bool _loading = false;
  bool _failed = false;
  List<SearchResult> _records = const [];
  late final _modules = [
    for (final section in SidebarMenu.menuItems)
      for (final item in section.subItems)
        SearchResult(
            id: item.routeId,
            title: item.displayTitle,
            subtitle: section.title,
            type: 'Workspace'),
    SearchResult(
        id: AppRoutes.settingsRoute,
        title: AppRoutes.getTitle(AppRoutes.settingsRoute),
        subtitle: 'Workspace',
        type: 'Workspace'),
    for (final item in SettingsData.items)
      SearchResult(
          id: item.id,
          title: item.title,
          subtitle: AppRoutes.getTitle(AppRoutes.settingsRoute),
          type: 'Setting'),
  ];

  List<SearchResult> get _results {
    final term = _field.text.trim().toLowerCase();
    final destinations = _scope == SearchScope.all
        ? _modules.where((m) =>
            m.title.toLowerCase().contains(term) ||
            m.subtitle.toLowerCase().contains(term))
        : const <SearchResult>[];
    return [..._records, ...destinations];
  }

  @override
  void dispose() {
    _pending?.cancel();
    _focus.dispose();
    _field.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _refresh({bool immediate = false}) {
    final generation = ++_generation;
    _pending?.cancel();
    final term = _field.text.trim();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    setState(() {
      _records = const [];
      _highlight = 0;
      _failed = false;
      _loading = term.isNotEmpty;
    });
    if (term.isEmpty) return;
    _pending =
        Timer(immediate ? Duration.zero : const Duration(milliseconds: 220),
            () async {
      try {
        final records = await widget.search(term, _scope);
        if (!mounted || generation != _generation) return;
        setState(() {
          _records = records;
          _loading = false;
        });
      } catch (_) {
        if (!mounted || generation != _generation) return;
        setState(() {
          _failed = true;
          _loading = false;
        });
      }
    });
  }

  void _move(int step) {
    final count = _results.length;
    if (count == 0 || _loading) return;
    setState(() => _highlight = (_highlight + step + count) % count);
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    final top = _highlight * _rowHeight;
    final bottom = top + _rowHeight - position.viewportDimension;
    if (top < position.pixels || bottom > position.pixels) {
      _scroll.jumpTo((top < position.pixels ? top : bottom)
          .clamp(0.0, position.maxScrollExtent));
    }
  }

  bool _canSubmit(SearchResult item) =>
      !_loading || item.title.toLowerCase() == _field.text.trim().toLowerCase();

  void _submit() {
    final items = _results;
    if (items.isNotEmpty && _canSubmit(items[_highlight])) {
      Navigator.pop(context, items[_highlight]);
    }
  }

  double get _rowHeight => (MediaQuery.textScalerOf(context).scale(36) + 20)
      .clamp(76.0, double.infinity);
  @override
  Widget build(BuildContext context) {
    final items = _results;
    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
      backgroundColor: LotusColors.ink,
      clipBehavior: Clip.antiAlias,
      shape: const RoundedRectangleBorder(
          borderRadius: LotusLayout.cardRadius,
          side: BorderSide(color: LotusColors.outline)),
      child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 660, maxHeight: 520),
          child: LayoutBuilder(builder: (context, box) {
            final compact = box.maxWidth < 480;
            final shortScope = box.maxWidth < 360 && _scope != SearchScope.all;
            return Column(children: [
              Padding(
                  padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
                  child: Row(children: [
                    PopupMenuButton<SearchScope>(
                      tooltip: 'Search in',
                      initialValue: _scope,
                      onSelected: (scope) {
                        _scope = scope;
                        _refresh(immediate: true);
                        _focus.requestFocus();
                      },
                      itemBuilder: (_) => [
                        for (final scope in SearchScope.values)
                          PopupMenuItem(value: scope, child: Text(scope.label))
                      ],
                      child: SizedBox(
                          height: 44,
                          child: Row(children: [
                            if (shortScope)
                              Tooltip(
                                  message: _scope.label,
                                  child: Icon(
                                      switch (_scope) {
                                        SearchScope.customer =>
                                          Icons.person_outline_rounded,
                                        SearchScope.supplier =>
                                          Icons.storefront_outlined,
                                        SearchScope.mobile =>
                                          Icons.phone_outlined,
                                        SearchScope.loan =>
                                          Icons.diamond_outlined,
                                        SearchScope.invoice =>
                                          Icons.receipt_long_outlined,
                                        SearchScope.all => Icons.search_rounded
                                      },
                                      color: LotusColors.gold,
                                      size: 20))
                            else
                              Text(_scope.label,
                                  style: LotusType.label
                                      .copyWith(color: LotusColors.gold)),
                            const Icon(Icons.expand_more_rounded,
                                color: LotusColors.gold, size: 18)
                          ])),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                        child: CallbackShortcuts(
                            bindings: {
                          const SingleActivator(LogicalKeyboardKey.enter):
                              _submit,
                          const SingleActivator(LogicalKeyboardKey.numpadEnter):
                              _submit,
                          const SingleActivator(LogicalKeyboardKey.arrowDown):
                              () => _move(1),
                          const SingleActivator(LogicalKeyboardKey.arrowUp):
                              () => _move(-1),
                          const SingleActivator(LogicalKeyboardKey.escape):
                              () => Navigator.pop(context),
                        },
                            child: TextField(
                              controller: _field,
                              focusNode: _focus,
                              autofocus: true,
                              style: LotusType.section,
                              textInputAction: TextInputAction.search,
                              onChanged: (_) => _refresh(),
                              onSubmitted: (_) => _submit(),
                              onEditingComplete: () {},
                              decoration: InputDecoration.collapsed(
                                  hintText: compact
                                      ? 'Search…'
                                      : 'Search records or open a workspace',
                                  hintStyle:
                                      LotusType.caption.copyWith(fontSize: 14)),
                            ))),
                    if (_field.text.isNotEmpty)
                      IconButton(
                          tooltip: 'Clear search',
                          onPressed: () {
                            _field.clear();
                            _refresh();
                            _focus.requestFocus();
                          },
                          icon: const Icon(Icons.clear_rounded,
                              color: LotusColors.muted)),
                    IconButton(
                        tooltip: 'Close search',
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded,
                            color: LotusColors.heading))
                  ])),
              if (_loading)
                const LinearProgressIndicator(
                    minHeight: 2, color: LotusColors.gold)
              else
                const Divider(height: 2, color: LotusColors.outline),
              if (box.maxHeight >= 196)
                Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    child: Row(children: [
                      Expanded(
                          child: Text(
                              _loading
                                  ? 'Searching…'
                                  : _field.text.isEmpty
                                      ? 'Workspaces'
                                      : '${items.length} results',
                              style: LotusType.label)),
                      if (!compact)
                        const Flexible(
                            flex: 3,
                            child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                    '↑ ↓  Select      Enter  Open      Esc  Close',
                                    style: LotusType.caption))),
                    ])),
              if (_failed && items.isNotEmpty && box.maxHeight >= 160)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: [
                    const Expanded(
                        child: Text('Records unavailable',
                            style: LotusType.caption)),
                    TextButton(
                        onPressed: () => _refresh(immediate: true),
                        child: const Text('Retry')),
                  ]),
                ),
              Expanded(
                  child: !_loading && items.isEmpty
                      ? Center(
                          child: SingleChildScrollView(
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                              Text(
                                  _failed
                                      ? 'Records could not be loaded'
                                      : _field.text.isEmpty
                                          ? 'Enter a search term'
                                          : 'No matches found',
                                  style: LotusType.label),
                              if (_failed)
                                TextButton(
                                    onPressed: () => _refresh(immediate: true),
                                    child: const Text('Retry')),
                            ])))
                      : ListView.builder(
                          controller: _scroll,
                          itemExtent: _rowHeight,
                          itemCount: items.length,
                          itemBuilder: (_, i) => _SearchRow(
                              item: items[i],
                              highlighted:
                                  i == _highlight && _canSubmit(items[i]),
                              onTap: () => Navigator.pop(context, items[i])))),
            ]);
          })),
    );
  }
}

class _SearchRow extends StatelessWidget {
  const _SearchRow(
      {required this.item, required this.highlighted, required this.onTap});
  final SearchResult item;
  final bool highlighted;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final icon = switch (item.type) {
      'Customer' => Icons.person_outline_rounded,
      'Supplier' => Icons.storefront_outlined,
      'Setting' => Icons.settings_outlined,
      'Invoice' => Icons.receipt_long_outlined,
      'Loan' => Icons.diamond_outlined,
      _ => Icons.grid_view_rounded
    };
    return Semantics(
        selected: highlighted,
        button: true,
        child: Material(
          color: highlighted ? LotusColors.raised : Colors.transparent,
          child: InkWell(
              onTap: onTap,
              child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: [
                    Icon(icon, color: LotusColors.gold, size: 21),
                    const SizedBox(width: 14),
                    Expanded(
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                          Text(item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: LotusType.label.copyWith(fontSize: 15)),
                          const SizedBox(height: 3),
                          Text(
                              item.type == 'Workspace' || item.type == 'Setting'
                                  ? item.subtitle
                                  : '${item.type} · ${item.subtitle}',
                              style: LotusType.caption,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                        ])),
                    const SizedBox(width: 8),
                    Icon(
                        highlighted
                            ? Icons.keyboard_return_rounded
                            : Icons.chevron_right_rounded,
                        color: LotusColors.muted,
                        size: 18),
                  ]))),
        ));
  }
}
