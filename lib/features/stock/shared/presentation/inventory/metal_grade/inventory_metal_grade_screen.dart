part of '../inventory_screen.dart';

class _InventoryMetalGradeScreen extends StatefulWidget {
  final StockCategory metal;
  final String? initialBatchCode;

  const _InventoryMetalGradeScreen({
    required this.metal,
    this.initialBatchCode,
  });

  @override
  State<_InventoryMetalGradeScreen> createState() =>
      _InventoryMetalGradeScreenState();
}

class _InventoryMetalGradeScreenState
    extends State<_InventoryMetalGradeScreen> {
  final _grades = InventoryGradeController();
  late final Future<List<_InventoryGradeSummary>> _gradeFuture;
  String? _selectedGrade;
  String _stockViewFilter = 'Live Stock';
  bool _openedInitialBatch = false;

  @override
  void initState() {
    super.initState();
    _gradeFuture = _grades.summaries(widget.metal);
    WidgetsBinding.instance
        .addPostFrameCallback((_) => _openInitialBatchIfNeeded());
  }

  Future<void> _openInitialBatchIfNeeded() async {
    if (_openedInitialBatch || !mounted) return;
    final batchCode = widget.initialBatchCode?.trim();
    if (batchCode == null || batchCode.isEmpty) return;
    _openedInitialBatch = true;
    final grade = await _grades.gradeForBatch(widget.metal, batchCode);
    if (!mounted || grade == null) return;
    _openGradeLedger(grade, initialBatchCode: batchCode);
  }

  @override
  Widget build(BuildContext context) {
    final ui = stockMetalUiFor(widget.metal);

    return Scaffold(
      backgroundColor: InvColors.bodyBg,
      appBar: _InventoryAppBar(onBack: () => Navigator.of(context).maybePop()),
      body: FutureBuilder<List<_InventoryGradeSummary>>(
        future: _gradeFuture,
        builder: (context, snapshot) {
          final grades = snapshot.data ?? const <_InventoryGradeSummary>[];
          final visibleGrades = _filterGradeSummaries(grades);
          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                  child: _buildHeader(ui, grades),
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
              else if (snapshot.hasError)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildMessageCard(
                    icon: Icons.error_outline_rounded,
                    title: 'Unable To Load ${ui.title} Grades',
                    message:
                        'Inventory records could not be grouped right now. Please try again after refreshing the inventory.',
                    accent: const Color(0xFFEF4444),
                  ),
                )
              else if (grades.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildMessageCard(
                    icon: ui.icon,
                    title: 'No ${ui.title} Stock Found',
                    message:
                        'Add ${ui.title.toLowerCase()} stock first. Grade cards will appear here automatically after stock is saved.',
                    accent: ui.accent,
                  ),
                )
              else if (visibleGrades.isEmpty) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                    child: _buildStockViewToolbar(ui, grades, visibleGrades),
                  ),
                ),
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildMessageCard(
                    icon: Icons.inventory_2_outlined,
                    title: 'No $_stockViewFilter Records',
                    message:
                        'Change the stock view to Live Stock, All Stock or Sold Out to review the required inventory records.',
                    accent: ui.accent,
                  ),
                ),
              ] else
                SliverMainAxisGroup(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                        child: _buildStockViewToolbar(
                          ui,
                          grades,
                          visibleGrades,
                        ),
                      ),
                    ),
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                      sliver: SliverToBoxAdapter(
                        child: _buildGradeGrid(ui, visibleGrades),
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

  Widget _buildStockViewToolbar(
    StockMetalUiData ui,
    List<_InventoryGradeSummary> grades,
    List<_InventoryGradeSummary> visibleGrades,
  ) {
    final soldOutCount = grades.where((grade) => grade.isSoldOut).length;
    final liveCount = grades.where((grade) => !grade.isSoldOut).length;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: InvColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D000000),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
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
                    selected: _stockViewFilter == filter,
                    accent: ui.accent,
                    onTap: () => setState(() => _stockViewFilter = filter),
                  ),
              ],
            ),
          ),
          Text(
            '${visibleGrades.length}/${grades.length} groups',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: InvColors.textDark,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '$liveCount live â€¢ $soldOutCount sold out',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: InvColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  List<_InventoryGradeSummary> _filterGradeSummaries(
    List<_InventoryGradeSummary> grades,
  ) {
    return grades.where((grade) {
      switch (_stockViewFilter) {
        case 'All Stock':
          return true;
        case 'Sold Out':
          return grade.isSoldOut;
        default:
          return !grade.isSoldOut;
      }
    }).toList(growable: false);
  }

  Widget _buildGradeGrid(
    StockMetalUiData ui,
    List<_InventoryGradeSummary> grades,
  ) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth >= 1260
            ? (constraints.maxWidth - 32) / 3
            : constraints.maxWidth >= 820
                ? (constraints.maxWidth - 16) / 2
                : constraints.maxWidth;

        return Wrap(
          spacing: 16,
          runSpacing: 16,
          children: [
            for (final grade in grades)
              SizedBox(
                width: width,
                child: _InventoryGradeSummaryCard(
                  grade: grade,
                  ui: ui,
                  selected: _selectedGrade == grade.gradeLabel,
                  onTap: () {
                    setState(() {
                      _selectedGrade = grade.gradeLabel;
                    });
                    _openGradeLedger(grade);
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildMessageCard({
    required IconData icon,
    required String title,
    required String message,
    required Color accent,
  }) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Center(
        child: Container(
          width: 520,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: InvColors.cardBorder),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 24,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(icon, color: accent, size: 28),
              ),
              const SizedBox(height: 16),
              Text(
                title,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: InvColors.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  height: 1.45,
                  fontWeight: FontWeight.w600,
                  color: InvColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _weight(double value) {
    return NumberFormat('##,##0.000', 'en_IN').format(value);
  }

  String _weightWithAdaptiveUnit(double value) {
    if (value.abs() >= 1000) {
      return '${NumberFormat('##,##0.###', 'en_IN').format(value / 1000)} kg';
    }
    return '${_weight(value)} g';
  }

  void _openGradeLedger(
    _InventoryGradeSummary grade, {
    String? initialBatchCode,
  }) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (_, animation, __) => _InventoryGradeDetailScreen(
          metal: widget.metal,
          grade: grade,
          initialBatchCode: initialBatchCode,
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
  }
}

class _HeaderMetric extends StatelessWidget {
  final String label;
  final String value;
  final Color textColor;

  const _HeaderMetric({
    required this.label,
    required this.value,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 148, maxWidth: 214),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.30),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.36)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.8,
              color: textColor.withValues(alpha: 0.70),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: value.length > 20 ? 13 : 15,
              fontWeight: FontWeight.w900,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
