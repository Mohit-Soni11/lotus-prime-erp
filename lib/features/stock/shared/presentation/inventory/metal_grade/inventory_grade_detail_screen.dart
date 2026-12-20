part of '../inventory_screen.dart';

class _InventoryGradeDetailScreen extends StatefulWidget {
  final StockCategory metal;
  final _InventoryGradeSummary grade;
  final String? initialBatchCode;

  const _InventoryGradeDetailScreen({
    required this.metal,
    required this.grade,
    this.initialBatchCode,
  });

  @override
  State<_InventoryGradeDetailScreen> createState() =>
      _InventoryGradeDetailScreenState();
}

class _InventoryGradeDetailScreenState
    extends State<_InventoryGradeDetailScreen> {
  void _updateView(VoidCallback change) => setState(change);

  final _grades = InventoryGradeController();
  final TextEditingController _batchSearchCtrl = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _silverProfileKey = GlobalKey();
  String _batchSearch = '';
  String _batchFilter = 'Live Stock';
  String _itemSummaryFilter = 'Live Stock';
  late Future<List<_InventoryBatchGroup>> _batchesFuture;
  bool _openedInitialBatchDossier = false;

  @override
  void initState() {
    super.initState();
    final batchCode = widget.initialBatchCode?.trim();
    if (batchCode != null && batchCode.isNotEmpty) {
      _batchSearch = batchCode;
      _batchSearchCtrl.text = batchCode;
      _batchFilter = 'All Stock';
      _itemSummaryFilter = 'All Stock';
    }
    _batchesFuture = _loadBatchGroups();
  }

  @override
  void dispose() {
    _batchSearchCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<List<_InventoryBatchGroup>> _loadBatchGroups({
    String? sourceBatchCode,
    bool includeAllInvoiceItems = false,
  }) async {
    final rows = await _grades.units(widget.metal, widget.grade.gradeLabel,
        sourceBatchCode: sourceBatchCode,
        includeAllInvoiceItems: includeAllInvoiceItems);
    final groups = <String, List<_InventoryGradeUnit>>{};
    for (final unit in rows) {
      groups
          .putIfAbsent(unit.batchCode, () => <_InventoryGradeUnit>[])
          .add(unit);
    }

    return groups.entries
        .map((entry) => _InventoryBatchGroup.fromUnits(entry.key, entry.value))
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final ui = stockMetalUiFor(widget.metal);
    final title = _inventoryGradeTitle(widget.metal, widget.grade.gradeLabel);
    final subtitle = _inventoryGradeSubtitle(
      widget.metal,
      widget.grade.gradeLabel,
      widget.grade.availablePieces,
      widget.grade.totalPieces,
      widget.grade.companyCount,
      widget.grade.purityGroupCount,
    );

    return Scaffold(
      backgroundColor: InvColors.bodyBg,
      appBar: _InventoryAppBar(onBack: () => Navigator.of(context).maybePop()),
      body: FutureBuilder<List<_InventoryBatchGroup>>(
        future: _batchesFuture,
        builder: (context, snapshot) {
          final batches = snapshot.data ?? const <_InventoryBatchGroup>[];
          _openInitialBatchDossierWhenReady(batches);
          final visibleBatches = _filterBatches(batches);
          return CustomScrollView(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 18),
                  child: _buildHeader(ui, title, subtitle, batches.length),
                ),
              ),
              if (snapshot.connectionState == ConnectionState.waiting)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(
                      color: ui.accent,
                      strokeWidth: 2.5,
                    ),
                  ),
                )
              else if (batches.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildEmptyState(ui),
                )
              else if (visibleBatches.isEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                    child: _buildSourceInvoiceToolbar(ui, batches, title),
                  ),
                ),
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildNoResultState(ui),
                ),
              ] else
                SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                        child: widget.metal == StockCategory.silver
                            ? KeyedSubtree(
                                key: _silverProfileKey,
                                child: _SilverBreakdownSection(
                                  batches: batches,
                                  ui: ui,
                                  weightFormatter: _weight,
                                ),
                              )
                            : _buildItemSummarySection(ui, batches),
                      ),
                    ),
                    if (widget.metal == StockCategory.silver)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                          child: _buildItemSummarySection(
                            ui,
                            batches,
                            onValuationProfileRequested:
                                _scrollToSilverValuationProfile,
                          ),
                        ),
                      ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                        child: _buildSourceInvoiceToolbar(ui, batches, title),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
                      sliver: SliverList.separated(
                        itemCount: visibleBatches.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 14),
                        itemBuilder: (context, index) {
                          final batch = visibleBatches[index];
                          return _InventoryBatchCard(
                            batch: batch,
                            ui: ui,
                            onTap: () => _openBatchDossier(batch),
                          );
                        },
                      ),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }

  bool _matchesBatchFilter(_InventoryBatchGroup batch) {
    switch (_batchFilter) {
      case 'Live Stock':
        return !batch.isSoldOut;
      case 'All Stock':
        return true;
      case 'Available':
        return batch.hasAvailableStock;
      case 'Partially Sold':
        return batch.isPartiallySold;
      case 'Sold Out':
        return batch.isSoldOut;
      case 'GST':
        return batch.isGst;
      case 'Attachment':
        return batch.valuation.hasAttachment;
      default:
        return true;
    }
  }

  String _weight(double value) {
    return NumberFormat('##,##0.000', 'en_IN').format(value);
  }

  void _openInitialBatchDossierWhenReady(List<_InventoryBatchGroup> batches) {
    if (_openedInitialBatchDossier || batches.isEmpty || !mounted) return;
    final targetBatch = widget.initialBatchCode?.trim();
    if (targetBatch == null || targetBatch.isEmpty) return;
    _InventoryBatchGroup? matchedBatch;
    for (final batch in batches) {
      if (batch.batchCode.toLowerCase() == targetBatch.toLowerCase()) {
        matchedBatch = batch;
        break;
      }
    }
    if (matchedBatch == null) return;
    _openedInitialBatchDossier = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _openBatchDossier(matchedBatch!);
    });
  }

  Future<void> _openBatchDossier(_InventoryBatchGroup batch) async {
    var dossierBatch = batch;
    final sourceBatchCode = batch.batchCode.trim();
    if (sourceBatchCode.isNotEmpty) {
      final sourceBatches = await _loadBatchGroups(
        sourceBatchCode: sourceBatchCode,
        includeAllInvoiceItems: true,
      );
      for (final sourceBatch in sourceBatches) {
        if (sourceBatch.batchCode.toLowerCase() ==
            sourceBatchCode.toLowerCase()) {
          dossierBatch = sourceBatch;
          break;
        }
      }
    }

    if (!mounted) return;
    final cleaned = await Navigator.of(context).push<bool>(
      PageRouteBuilder<bool>(
        pageBuilder: (_, animation, __) => _InventoryBatchDossierScreen(
          reconciliation: _grades.reconciliation,
          metal: widget.metal,
          grade: widget.grade,
          batch: dossierBatch,
        ),
        transitionsBuilder: (_, animation, __, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.025, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
    if (cleaned == true && mounted) {
      setState(() {
        _batchesFuture = _loadBatchGroups();
      });
    }
  }
}
