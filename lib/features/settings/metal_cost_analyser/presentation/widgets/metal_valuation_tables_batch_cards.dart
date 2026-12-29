part of 'metal_valuation_tables.dart';

class _BatchValuationCard extends StatelessWidget {
  final BatchValuationRow row;
  final VoidCallback? onTap;

  const _BatchValuationCard({
    required this.row,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFCF7),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: MetalValuationColors.line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  MetalValuationMetalImage(
                    metalType: row.metalType,
                    borderColor: MetalValuationColors.line,
                    fallbackColor: MetalValuationColors.goldDark,
                    size: 42,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          row.batchCode,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MetalValuationText.sectionTitle.copyWith(
                            fontSize: 17,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${formatDate(row.createdAt)}  |  ${row.supplierName}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: MetalValuationText.body.copyWith(
                            fontSize: 12,
                            color: MetalValuationColors.mutedInk,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onTap != null)
                    const Icon(
                      Icons.arrow_forward_rounded,
                      color: MetalValuationColors.goldDark,
                      size: 20,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final factColumns = constraints.maxWidth < 420
                      ? 2
                      : constraints.maxWidth < 820
                          ? 3
                          : 4;
                  return GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: factColumns,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: factColumns == 2 ? 2.65 : 3.25,
                    children: [
                      _CardFact(
                        label: 'Total Units',
                        value: '${row.totalUnits}',
                      ),
                      _CardFact(
                        label: 'Total Net Weight',
                        value: formatGram(row.totalNetWeight),
                        valueColor: MetalValuationColors.green,
                      ),
                      _CardFact(
                        label: 'Purity',
                        value: formatPercent(row.purityPercent),
                        valueColor: MetalValuationColors.green,
                      ),
                      _CardFact(
                        label: 'Wastage',
                        value: formatPercent(row.wastagePercent),
                        valueColor: MetalValuationColors.blue,
                      ),
                      _CardFact(
                        label: 'Valuation Purity',
                        value: formatPercent(row.valuationPurityPercent),
                        valueColor: MetalValuationColors.goldDark,
                      ),
                      _CardFact(
                        label: 'Total Valuation Fine',
                        value: formatGram(row.valuationFineWeight),
                        valueColor: MetalValuationColors.goldDark,
                      ),
                      _CardFact(
                        label: 'Rate',
                        value: '${formatMoney(row.ratePerGram)}/g',
                        valueColor: MetalValuationColors.goldDark,
                      ),
                      _CardFact(
                        label: 'Making',
                        value: formatMoney(row.makingAmount),
                      ),
                      _CardFact(
                        label: 'Valuation Cost',
                        value: formatMoney(row.totalCost),
                        valueColor: MetalValuationColors.goldDark,
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CardFact extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _CardFact({
    required this.label,
    required this.value,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: MetalValuationColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MetalValuationText.label.copyWith(fontSize: 11),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: MetalValuationText.body.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: valueColor ?? MetalValuationColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _TablePanel extends StatefulWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String emptyMessage;
  final List<String> columns;
  final int rowCount;
  final List<String> Function(int index) rowBuilder;
  final bool Function(int row, int column)? isLinked;
  final void Function(int rowIndex, int columnIndex)? onCellTap;

  const _TablePanel({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.emptyMessage,
    required this.columns,
    required this.rowCount,
    required this.rowBuilder,
    this.isLinked,
    this.onCellTap,
  });

  @override
  State<_TablePanel> createState() => _TablePanelState();
}

class _TablePanelState extends State<_TablePanel> {
  static const pageSize = 40;
  int page = 0;

  @override
  void didUpdateWidget(_TablePanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (page * pageSize >= widget.rowCount) page = 0;
  }

  @override
  Widget build(BuildContext context) {
    final start = page * pageSize;
    final end = (start + pageSize).clamp(0, widget.rowCount);
    final rows = [for (var i = start; i < end; i++) widget.rowBuilder(i)];

    return Container(
      decoration: valuationPanelDecoration(color: Colors.white),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: _PanelHeading(
              title: widget.title,
              subtitle: widget.subtitle,
              icon: widget.icon,
              countLabel: '${widget.rowCount} rows',
            ),
          ),
          const Divider(height: 1, color: MetalValuationColors.line),
          if (rows.isEmpty)
            Padding(
              padding: const EdgeInsets.all(30),
              child: _PanelEmptyState(message: widget.emptyMessage),
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minWidth: constraints.maxWidth,
                    ),
                    child: DataTable(
                      headingRowHeight: 48,
                      dataRowMinHeight: 48,
                      dataRowMaxHeight: 58,
                      columnSpacing: 26,
                      headingTextStyle: MetalValuationText.label.copyWith(
                        fontSize: 12,
                      ),
                      dataTextStyle: MetalValuationText.body.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                      columns: widget.columns
                          .map((column) => DataColumn(label: Text(column)))
                          .toList(),
                      rows: [
                        for (var index = 0; index < rows.length; index++)
                          DataRow(
                            cells: [
                              for (var columnIndex = 0;
                                  columnIndex < rows[index].length;
                                  columnIndex++)
                                DataCell(
                                  _TableCellText(
                                    value: rows[index][columnIndex],
                                    isLink: widget.isLinked?.call(
                                            start + index, columnIndex) ==
                                        true,
                                  ),
                                  onTap: widget.isLinked?.call(
                                              start + index, columnIndex) ==
                                          true
                                      ? () => widget.onCellTap?.call(
                                            start + index,
                                            columnIndex,
                                          )
                                      : null,
                                ),
                            ],
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          if (widget.rowCount > pageSize)
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text('${start + 1}–$end of ${widget.rowCount}',
                  style: MetalValuationText.body),
              IconButton(
                  tooltip: 'Previous page',
                  onPressed: page == 0 ? null : () => setState(() => page--),
                  icon: const Icon(Icons.chevron_left)),
              IconButton(
                  tooltip: 'Next page',
                  onPressed: end == widget.rowCount
                      ? null
                      : () => setState(() => page++),
                  icon: const Icon(Icons.chevron_right)),
            ]),
        ],
      ),
    );
  }
}

class _TableCellText extends StatelessWidget {
  final String value;
  final bool isLink;

  const _TableCellText({
    required this.value,
    required this.isLink,
  });

  @override
  Widget build(BuildContext context) {
    final displayValue = value.isEmpty ? 'Not recorded' : value;
    final text = Text(
      displayValue,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: isLink
          ? MetalValuationText.body.copyWith(
              color: MetalValuationColors.blue,
              fontSize: 13,
              fontWeight: FontWeight.w900,
              decoration: TextDecoration.underline,
              decorationColor: MetalValuationColors.blue,
            )
          : null,
    );

    if (!isLink) return text;
    return MouseRegion(cursor: SystemMouseCursors.click, child: text);
  }
}

class _PanelHeading extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final String countLabel;

  const _PanelHeading({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.countLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: MetalValuationColors.gold.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: MetalValuationColors.goldDark, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: MetalValuationText.sectionTitle),
              const SizedBox(height: 3),
              Text(subtitle, style: MetalValuationText.body),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: MetalValuationColors.gold.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: MetalValuationColors.line),
          ),
          child: Text(
            countLabel,
            style: MetalValuationText.label.copyWith(
              color: MetalValuationColors.goldDark,
            ),
          ),
        ),
      ],
    );
  }
}

class _PanelEmptyState extends StatelessWidget {
  final String message;

  const _PanelEmptyState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(child: Text(message, style: MetalValuationText.body));
  }
}
