part of 'gstr1_portal_sections.dart';

class _HsnPanel extends StatelessWidget {
  const _HsnPanel({
    required this.title,
    required this.rows,
    required this.accent,
  });

  final String title;
  final List<GstHsnSummaryRow> rows;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return GstReportPanel(
      title: title,
      subtitle: 'Table 12 HSN-wise outward supply summary',
      icon: Icons.grid_on_rounded,
      trailing: _SmallPill(
        label: '${GstReportFormatters.count(rows.length)} HSN',
        accent: accent,
      ),
      child: rows.isEmpty
          ? const GstReportEmptyState(message: 'No HSN summary rows found.')
          : _PortalGrid(
              minWidth: 760,
              headers: const [
                _GridCell('HSN', 10),
                _GridCell('Description', 18),
                _GridCell('Rate', 8),
                _GridCell('Qty', 8),
                _GridCell('Taxable', 13),
                _GridCell('GST', 11),
                _GridCell('Invoice Value', 13),
              ],
              rows: [
                for (final row in rows)
                  [
                    _GridCell(row.hsnCode, 10, strong: true),
                    _GridCell(row.description, 18),
                    _GridCell(GstReportFormatters.rate(row.gstRate), 8),
                    _GridCell(GstReportFormatters.count(row.quantity), 8),
                    _GridCell(
                      GstReportFormatters.money(row.taxableAmount),
                      13,
                      strong: true,
                    ),
                    _GridCell(
                      GstReportFormatters.money(row.gstAmount),
                      11,
                      strong: true,
                    ),
                    _GridCell(
                      GstReportFormatters.money(row.invoiceValue),
                      13,
                      strong: true,
                    ),
                  ],
              ],
            ),
    );
  }
}

class _PortalGrid extends StatelessWidget {
  const _PortalGrid({
    required this.minWidth,
    required this.headers,
    required this.rows,
  });

  final double minWidth;
  final List<_GridCell> headers;
  final List<List<_GridCell>> rows;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            constraints.maxWidth < minWidth ? minWidth : constraints.maxWidth;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(
            width: width,
            child: Column(
              children: [
                _GridLine(cells: headers, isHeader: true),
                const SizedBox(height: 8),
                for (final row in rows) ...[
                  _GridLine(cells: row),
                  if (row != rows.last) const SizedBox(height: 8),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GridLine extends StatelessWidget {
  const _GridLine({
    required this.cells,
    this.isHeader = false,
  });

  final List<_GridCell> cells;
  final bool isHeader;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color:
            isHeader ? GstReportColors.bodySubtle : GstReportColors.bodyPanel,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: GstReportColors.bodyBorder),
      ),
      child: Row(
        children: [
          for (var index = 0; index < cells.length; index++) ...[
            Expanded(
              flex: cells[index].flex,
              child: Text(
                cells[index].label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GstReportStyles.body.copyWith(
                  color: isHeader
                      ? GstReportColors.textMuted
                      : GstReportColors.textPrimary,
                  fontSize: isHeader ? 11.5 : 12.5,
                  fontWeight: isHeader || cells[index].strong
                      ? FontWeight.w900
                      : FontWeight.w700,
                ),
              ),
            ),
            if (index != cells.length - 1) const SizedBox(width: 12),
          ],
        ],
      ),
    );
  }
}

class _GridCell {
  const _GridCell(this.label, this.flex, {this.strong = false});

  final String label;
  final int flex;
  final bool strong;
}

class _SmallPill extends StatelessWidget {
  const _SmallPill({
    required this.label,
    required this.accent,
  });

  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GstReportStyles.body.copyWith(
          color: accent,
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _StatusTile extends StatelessWidget {
  const _StatusTile({required this.data});

  final _StatusTileData data;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 116,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: GstReportColors.bodySubtle,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: GstReportColors.bodyBorder),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: GstReportColors.taxGreen.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(data.icon, color: GstReportColors.taxGreen, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  data.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GstReportStyles.body.copyWith(
                    color: GstReportColors.textPrimary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  data.status,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GstReportStyles.body.copyWith(
                    color: GstReportColors.success,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  data.note,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GstReportStyles.body.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusTileData {
  const _StatusTileData({
    required this.title,
    required this.status,
    required this.note,
    required this.icon,
  });

  final String title;
  final String status;
  final String note;
  final IconData icon;
}
