part of 'sales_report_app_bar.dart';

class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool loading;

  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        onPressed: onPressed,
        style: IconButton.styleFrom(
          fixedSize: const Size(42, 42),
          backgroundColor: SalesReportColors.shellBorder.withValues(alpha: 0.3),
          foregroundColor: SalesReportColors.shellTitle,
          disabledForegroundColor:
              SalesReportColors.shellMuted.withValues(alpha: 0.45),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: SalesReportColors.shellBorder),
          ),
        ),
        icon: loading
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: SalesReportColors.brandGold,
                ),
              )
            : Icon(icon, size: 18),
      ),
    );
  }
}

class _HeaderExportMenu extends StatelessWidget {
  final List<SalesReportExportMenuItem> items;
  final ValueChanged<SalesReportExportAction>? onSelected;

  const _HeaderExportMenu({
    required this.items,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Export report',
      child: PopupMenuButton<SalesReportExportAction>(
        enabled: onSelected != null,
        tooltip: '',
        onSelected: onSelected,
        offset: const Offset(0, 48),
        constraints: const BoxConstraints(minWidth: 280, maxWidth: 320),
        itemBuilder: (_) => [
          for (final item in items)
            PopupMenuItem<SalesReportExportAction>(
              key: ValueKey('sales-report-export-${item.action.name}'),
              value: item.action,
              height: 44,
              child: _ExportOptionRow(item: item),
            ),
        ],
        child: Container(
          width: 104,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: SalesReportColors.shellBorder.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: SalesReportColors.shellBorder),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                SalesReportIcons.export,
                size: 18,
                color: SalesReportColors.shellTitle,
              ),
              SizedBox(width: 8),
              Text(
                'EXPORT',
                style: TextStyle(
                  color: SalesReportColors.shellTitle,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExportOptionRow extends StatelessWidget {
  final SalesReportExportMenuItem item;

  const _ExportOptionRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(item.icon, size: 18, color: SalesReportColors.brandGold),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: SalesReportStyles.body.copyWith(
              color: SalesReportColors.textPrimary,
              fontWeight: FontWeight.w900,
              fontSize: 13,
              letterSpacing: 0,
            ),
          ),
        ),
      ],
    );
  }
}
