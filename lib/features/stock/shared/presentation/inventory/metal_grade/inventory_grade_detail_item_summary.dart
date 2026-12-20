part of '../inventory_screen.dart';

extension _InventoryGradeDetailItemSummary on _InventoryGradeDetailScreenState {
  Widget _buildItemSummarySection(
      StockMetalUiData ui, List<_InventoryBatchGroup> batches,
      {VoidCallback? onValuationProfileRequested}) {
    final allItems = _buildItemSummaries(batches);
    final items = _filterItemSummaries(allItems);
    if (allItems.isEmpty) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: InvColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: ui.accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.inventory_2_rounded, color: ui.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Grade Item Summary',
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: InvColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Item-wise available, sold and total weight for this selected grade.',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: InvColors.textDark,
                      ),
                    ),
                  ],
                ),
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final filter in const [
                    'Live Stock',
                    'All Stock',
                    'Sold Out',
                  ])
                    _BatchFilterChip(
                      label: filter,
                      selected: _itemSummaryFilter == filter,
                      accent: ui.accent,
                      onTap: () =>
                          _updateView(() => _itemSummaryFilter = filter),
                    ),
                ],
              ),
              const SizedBox(width: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: ui.accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: ui.accent.withValues(alpha: 0.24)),
                ),
                child: Text(
                  '${items.length}/${allItems.length} items',
                  style: GoogleFonts.inter(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: ui.accent,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (items.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 18),
              decoration: BoxDecoration(
                color: ui.accent.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: ui.accent.withValues(alpha: 0.16)),
              ),
              child: Text(
                'No $_itemSummaryFilter item summary available in this grade.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: InvColors.textMuted,
                ),
              ),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth >= 1160
                    ? (constraints.maxWidth - 24) / 3
                    : constraints.maxWidth >= 760
                        ? (constraints.maxWidth - 12) / 2
                        : constraints.maxWidth;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final item in items)
                      SizedBox(
                        width: width,
                        child: _GradeItemSummaryCard(
                          item: item,
                          ui: ui,
                          weightFormatter: _weight,
                          onValuationProfileRequested:
                              onValuationProfileRequested,
                        ),
                      ),
                  ],
                );
              },
            ),
        ],
      ),
    );
  }

  List<_InventoryItemSummary> _buildItemSummaries(
    List<_InventoryBatchGroup> batches,
  ) {
    final summaries = <String, _InventoryItemSummaryAccumulator>{};
    for (final batch in batches) {
      for (final unit in batch.units) {
        final name = _itemSummaryGroupName(unit);
        final unitLabel = _inventoryQuantityUnitLabel(unit);
        final key = '${name.toLowerCase()}::$unitLabel';
        summaries.putIfAbsent(
          key,
          () => _InventoryItemSummaryAccumulator(name, unitLabel),
        );
        summaries[key]!.add(unit);
      }
    }

    final items = summaries.values.map((entry) => entry.toSummary()).toList();
    items.sort((a, b) {
      final status = a.statusRank.compareTo(b.statusRank);
      if (status != 0) return status;
      return a.itemType.compareTo(b.itemType);
    });
    return items;
  }

  List<_InventoryItemSummary> _filterItemSummaries(
    List<_InventoryItemSummary> items,
  ) {
    return items.where((item) {
      switch (_itemSummaryFilter) {
        case 'All Stock':
          return true;
        case 'Sold Out':
          return item.isSoldOut;
        default:
          return !item.isSoldOut;
      }
    }).toList(growable: false);
  }

  String _itemSummaryGroupName(_InventoryGradeUnit unit) {
    final itemType = unit.itemType.trim();
    if (itemType.isNotEmpty) return _titleCase(itemType);
    final itemName = unit.itemName.trim();
    if (itemName.isNotEmpty) return _titleCase(itemName);
    return 'Unnamed Stock Item';
  }

  void _scrollToSilverValuationProfile() {
    final context = _silverProfileKey.currentContext;
    if (context == null) return;
    Scrollable.ensureVisible(
      context,
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      alignment: 0.05,
    );
  }

  List<_InventoryBatchGroup> _filterBatches(
      List<_InventoryBatchGroup> batches) {
    final query = _batchSearch.trim().toLowerCase();
    return batches.where((batch) {
      final textMatch = query.isEmpty || batch.searchText.contains(query);
      return textMatch && _matchesBatchFilter(batch);
    }).toList(growable: false);
  }
}
