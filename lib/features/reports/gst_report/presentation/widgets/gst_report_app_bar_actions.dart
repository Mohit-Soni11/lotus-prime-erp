part of 'gst_report_app_bar.dart';

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.loading = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        onPressed: onPressed,
        style: IconButton.styleFrom(
          fixedSize: const Size(42, 42),
          backgroundColor: GstReportColors.shellBorder.withValues(alpha: 0.3),
          foregroundColor: GstReportColors.shellTitle,
          disabledForegroundColor:
              GstReportColors.shellMuted.withValues(alpha: 0.45),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: GstReportColors.shellBorder),
          ),
        ),
        icon: loading
            ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: GstReportColors.brandGold,
                ),
              )
            : Icon(icon, size: 18),
      ),
    );
  }
}

class _HeaderExportMenu extends StatelessWidget {
  const _HeaderExportMenu({
    required this.items,
    required this.onSelected,
  });

  final List<GstReportExportMenuItem> items;
  final ValueChanged<GstReportExportAction>? onSelected;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Export GST report',
      child: PopupMenuButton<GstReportExportAction>(
        enabled: onSelected != null,
        tooltip: '',
        onSelected: onSelected,
        offset: const Offset(0, 48),
        constraints: const BoxConstraints(minWidth: 380, maxWidth: 430),
        itemBuilder: (_) => _menuEntries(),
        child: Container(
          width: 104,
          height: 42,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: GstReportColors.shellBorder.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: GstReportColors.shellBorder),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                GstReportIcons.export,
                size: 18,
                color: GstReportColors.shellTitle,
              ),
              SizedBox(width: 8),
              Text(
                'EXPORT',
                style: TextStyle(
                  color: GstReportColors.shellTitle,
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

  List<PopupMenuEntry<GstReportExportAction>> _menuEntries() {
    final entries = <PopupMenuEntry<GstReportExportAction>>[];
    String? currentSection;
    for (final item in items) {
      if (item.section != currentSection) {
        currentSection = item.section;
        entries.add(_ExportSectionHeader(title: item.section));
      }
      entries.add(
        PopupMenuItem<GstReportExportAction>(
          key: ValueKey('gst-report-export-${item.action.name}'),
          value: item.action,
          height: item.subtitle.isEmpty ? 44 : 58,
          child: _ExportMenuRow(item: item),
        ),
      );
    }
    return entries;
  }
}

class _ExportSectionHeader extends PopupMenuEntry<GstReportExportAction> {
  const _ExportSectionHeader({required this.title});

  final String title;

  @override
  double get height => 30;

  @override
  bool represents(GstReportExportAction? value) => false;

  @override
  State<_ExportSectionHeader> createState() => _ExportSectionHeaderState();
}

class _ExportSectionHeaderState extends State<_ExportSectionHeader> {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 11, 14, 5),
      child: Text(
        widget.title.toUpperCase(),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GstReportStyles.body.copyWith(
          color: GstReportColors.textSecondary,
          fontSize: 10,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _ExportMenuRow extends StatelessWidget {
  const _ExportMenuRow({required this.item});

  final GstReportExportMenuItem item;

  @override
  Widget build(BuildContext context) {
    final color =
        item.primary ? GstReportColors.brandGold : GstReportColors.taxGreen;
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: item.primary ? 0.18 : 0.1),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(item.icon, size: 17, color: color),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GstReportStyles.body.copyWith(
                  color: GstReportColors.textPrimary,
                  fontWeight: FontWeight.w900,
                ),
              ),
              if (item.subtitle.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  item.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GstReportStyles.body.copyWith(
                    color: GstReportColors.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
