part of '../girvi_invoice_hub_screen.dart';

class _GirviDocumentFormatPickerPanel extends StatelessWidget {
  const _GirviDocumentFormatPickerPanel({
    required this.selectedFormat,
    required this.labelFor,
    required this.shortNameFor,
    required this.paperSpecFor,
    required this.useCaseFor,
    required this.onSelect,
    required this.onClose,
  });

  final GirviInvoiceFormat selectedFormat;
  final String Function(GirviInvoiceFormat) labelFor;
  final String Function(GirviInvoiceFormat) shortNameFor;
  final String Function(GirviInvoiceFormat) paperSpecFor;
  final String Function(GirviInvoiceFormat) useCaseFor;
  final ValueChanged<GirviInvoiceFormat> onSelect;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final panelWidth = width < 560 ? width - 24 : 420.0;

    return Container(
      width: panelWidth,
      height: double.infinity,
      margin: const EdgeInsets.fromLTRB(0, 16, 16, 16),
      decoration: BoxDecoration(
        color: GirviColors.shellPanelBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: GirviColors.shellBorder),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 28,
            offset: Offset(-10, 0),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 12, 14),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: GirviColors.brandGold.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.print_rounded,
                      color: GirviColors.brandGold,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'DOCUMENT FORMAT',
                          style: GoogleFonts.inter(
                            color: GirviColors.shellTextTitle,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Choose Girvi invoice paper and counter copy size',
                          style: GoogleFonts.inter(
                            color: GirviColors.shellTextMuted,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: onClose,
                    icon: const Icon(
                      Icons.close_rounded,
                      color: GirviColors.shellTextMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: GirviColors.shellBorder, height: 1),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsets.all(14),
                itemBuilder: (context, index) {
                  final format = GirviInvoiceFormat.values[index];
                  return _GirviDocumentFormatOptionTile(
                    format: format,
                    selected: format == selectedFormat,
                    label: labelFor(format),
                    shortName: shortNameFor(format),
                    paperSpec: paperSpecFor(format),
                    useCase: useCaseFor(format),
                    onTap: () => onSelect(format),
                  );
                },
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemCount: GirviInvoiceFormat.values.length,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GirviDocumentFormatOptionTile extends StatelessWidget {
  const _GirviDocumentFormatOptionTile({
    required this.format,
    required this.selected,
    required this.label,
    required this.shortName,
    required this.paperSpec,
    required this.useCase,
    required this.onTap,
  });

  final GirviInvoiceFormat format;
  final bool selected;
  final String label;
  final String shortName;
  final String paperSpec;
  final String useCase;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: selected
              ? GirviColors.brandGold.withValues(alpha: 0.10)
              : GirviColors.shellBg.withValues(alpha: 0.62),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? GirviColors.brandGold : GirviColors.shellBorder,
            width: selected ? 1.4 : 1,
          ),
        ),
        child: Row(
          children: [
            _GirviFormatIcon(format: format),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: selected
                          ? GirviColors.brandGold
                          : GirviColors.shellTextTitle,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '$shortName  |  $paperSpec  |  $useCase',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: GirviColors.shellTextMuted,
                      fontSize: 12.5,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(
              selected
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color:
                  selected ? GirviColors.brandGold : GirviColors.shellTextMuted,
              size: 21,
            ),
          ],
        ),
      ),
    );
  }
}

class _GirviFormatIcon extends StatelessWidget {
  const _GirviFormatIcon({required this.format});

  final GirviInvoiceFormat format;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: GirviColors.brandGold.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: GirviColors.brandGold.withValues(alpha: 0.28),
        ),
      ),
      child: Icon(
        format == GirviInvoiceFormat.a4
            ? Icons.description_outlined
            : Icons.view_compact_alt_rounded,
        color: GirviColors.brandGold,
        size: 21,
      ),
    );
  }
}
