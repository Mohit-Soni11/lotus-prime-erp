// ==========================================
// FILE: pos_print_selector_sheet.dart
// TYPE: Smart UI Component (Bottom Sheet)
// DESCRIPTION: Premium print format selector with live size thumbnails,
//              copy count selector, and duplicate stamp toggle.
// Live PDF Preview update
// Invisible Copy Count Text & Premium UI Polish
// ==========================================

import 'package:flutter/material.dart';
import '../../../core/pdf/lotus_pdf_page_counter.dart';
import '../../../core/printing/lotus_pdf_print_dispatcher.dart';
import '../../../theme/sales/sales_pos_theme/sales_pos_theme.dart';
import '../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import '../../../logic/sales_orders/sales_pos/pos_invoice_controller.dart';
import 'pos_invoice_template_selector.dart';
part 'pos_print_selector_sheet_advanced_options.dart';
part 'pos_print_selector_sheet_options.dart';

class PosPrintSelectorSheet extends StatefulWidget {
  final PosInvoiceController invoiceCtrl;
  final VoidCallback onPrint;

  const PosPrintSelectorSheet({
    super.key,
    required this.invoiceCtrl,
    required this.onPrint,
  });

  static Future<void> show(
    BuildContext context, {
    required PosInvoiceController invoiceCtrl,
    required VoidCallback onPrint,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PosPrintSelectorSheet(
        invoiceCtrl: invoiceCtrl,
        onPrint: onPrint,
      ),
    );
  }

  @override
  State<PosPrintSelectorSheet> createState() => _PosPrintSelectorSheetState();
}

class _PosPrintSelectorSheetState extends State<PosPrintSelectorSheet>
    with SingleTickerProviderStateMixin {
  void _updateView(VoidCallback change) => setState(change);

  late AnimationController _animCtrl;
  late Animation<double> _slideAnim;

  late PrintFormat _selected;
  late String _selectedTemplateId;
  int _copies = 1;
  bool _duplicateStamp = false;
  bool _useDriverSettings = true;
  LotusPrintColorMode _printColorMode = LotusPrintColorMode.color;

  @override
  void initState() {
    super.initState();
    _selected = widget.invoiceCtrl.selectedFormat;
    _selectedTemplateId = widget.invoiceCtrl.selectedTemplateId;
    _copies = widget.invoiceCtrl.printCopies;
    _duplicateStamp = _copies > 1 && widget.invoiceCtrl.includeDuplicateStamp;
    _useDriverSettings = widget.invoiceCtrl.usePrinterDriverSettings;
    _printColorMode = widget.invoiceCtrl.printColorMode;

    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _slideAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic);
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  int? get _estimatedTotalPages {
    final currentTotal =
        LotusPdfPageCounter.tryCountPages(widget.invoiceCtrl.pdfBytes);
    final currentPagesPerCopy = LotusPdfPageCounter.pagesPerCopy(
      totalPages: currentTotal,
      copies: widget.invoiceCtrl.printCopies,
    );
    if (currentPagesPerCopy == null) return currentTotal;
    return currentPagesPerCopy * _copies;
  }

  String _copySubtitle() {
    final currentTotal =
        LotusPdfPageCounter.tryCountPages(widget.invoiceCtrl.pdfBytes);
    final currentPagesPerCopy = LotusPdfPageCounter.pagesPerCopy(
      totalPages: currentTotal,
      copies: widget.invoiceCtrl.printCopies,
    );
    final estimatedTotal = _estimatedTotalPages;
    if (currentPagesPerCopy == null || estimatedTotal == null) {
      return 'Print multiple copies at once';
    }
    return '${LotusPdfPageCounter.pageLabel(currentPagesPerCopy)} per copy - ${LotusPdfPageCounter.pageLabel(estimatedTotal)} total';
  }

  @override
  Widget build(BuildContext context) {
    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero)
          .animate(_slideAnim),
      child: Container(
        decoration: const BoxDecoration(
          color: SalesPosColors.shellBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHandle(),
            _buildHeader(),
            const _GoldDivider(),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildFormatGrid(),
                    const SizedBox(height: 20),
                    if (_selected == PrintFormat.a4) ...[
                      _buildTemplateSelector(),
                      const SizedBox(height: 20),
                    ],
                    _buildPreviewThumbnail(),
                    const SizedBox(height: 20),
                    _buildAdvancedOptions(),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
            const _GoldDivider(),
            _buildActionBar(),
          ],
        ),
      ),
    );
  }

  Widget _buildHandle() => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 4),
        child: Center(
          child: Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: SalesPosColors.bodyBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
      );

  Widget _buildHeader() => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 16, 14),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: SalesPosColors.brandGold.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: SalesPosColors.brandGold.withValues(alpha: 0.30)),
              ),
              child: const Icon(Icons.print_rounded,
                  color: SalesPosColors.brandGold, size: 22),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text("SELECT PRINT FORMAT",
                        style: TextStyle(
                            color: SalesPosColors.shellTextTitle,
                            fontSize: SalesPosStyles.fontBody,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0)),
                    SizedBox(height: 2),
                    Text("Choose template, paper size and print options",
                        style: TextStyle(
                            color: SalesPosColors.shellTextMuted,
                            fontSize: SalesPosStyles.fontCaption)),
                  ]),
            ),
            IconButton(
              icon: const Icon(Icons.close_rounded,
                  color: SalesPosColors.shellTextMuted),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      );

  Widget _buildFormatGrid() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("PAPER SIZE",
            style: TextStyle(
                color: SalesPosColors.shellTextMuted,
                fontSize: SalesPosStyles.fontCaption,
                fontWeight: FontWeight.w700,
                letterSpacing: 0)),
        const SizedBox(height: 10),
        Row(
          children: PrintFormat.values
              .map((fmt) => Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                          right: fmt == PrintFormat.thermal2inch ? 0 : 10),
                      child: _FormatOptionCard(
                        format: fmt,
                        isSelected: _selected == fmt,
                        onTap: () {
                          setState(() => _selected = fmt);
                          widget.invoiceCtrl.switchFormat(fmt);
                        },
                      ),
                    ),
                  ))
              .toList(),
        ),
      ],
    );
  }

  Widget _buildTemplateSelector() {
    return PosInvoiceTemplateSelector(
      selectedTemplateId: _selectedTemplateId,
      onChanged: (templateId) {
        setState(() => _selectedTemplateId = templateId);
        widget.invoiceCtrl.selectPrintTemplate(templateId);
      },
    );
  }

  Widget _buildPreviewThumbnail() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("SIZE PREVIEW",
            style: TextStyle(
                color: SalesPosColors.shellTextMuted,
                fontSize: SalesPosStyles.fontCaption,
                fontWeight: FontWeight.w700,
                letterSpacing: 0)),
        const SizedBox(height: 10),
        Container(
          height: 130,
          decoration: BoxDecoration(
              color: SalesPosColors.bodyBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: SalesPosColors.bodyBorder),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                )
              ]),
          child: Center(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (child, anim) =>
                  ScaleTransition(scale: anim, child: child),
              child: _PaperSizeThumbnail(
                  key: ValueKey(_selected), format: _selected),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildActionBar() {
    final estimatedTotalPages = _estimatedTotalPages;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 14, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Row(
        children: [
          Expanded(
            flex: 1,
            child: SizedBox(
              height: 52,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: SalesPosColors.shellTextMuted,
                  side: const BorderSide(color: SalesPosColors.bodyBorder),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text("CANCEL",
                    style: TextStyle(
                        fontWeight: FontWeight.w800, letterSpacing: 0)),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: SizedBox(
              height: 52,
              child: ElevatedButton.icon(
                onPressed: () {
                  widget.invoiceCtrl.selectedFormat = _selected;
                  widget.invoiceCtrl.selectedTemplateId = _selectedTemplateId;
                  widget.invoiceCtrl.printCopies = _copies;
                  widget.invoiceCtrl.includeDuplicateStamp =
                      _copies > 1 && _duplicateStamp;
                  widget.invoiceCtrl.usePrinterDriverSettings =
                      _useDriverSettings;
                  widget.invoiceCtrl.printColorMode = _printColorMode;
                  Navigator.pop(context);
                  widget.onPrint();
                },
                icon: const Icon(Icons.print_rounded,
                    color: Colors.white, size: 20),
                label: Text(
                    estimatedTotalPages == null
                        ? "PRINT NOW  ($_copies ${_copies == 1 ? 'COPY' : 'COPIES'})"
                        : "PRINT NOW  (${LotusPdfPageCounter.pageLabel(estimatedTotalPages).toUpperCase()})",
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: SalesPosStyles.fontLabel,
                        letterSpacing: 0)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SalesPosColors.brandGold,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
