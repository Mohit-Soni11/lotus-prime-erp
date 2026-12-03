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

  Widget _buildAdvancedOptions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text("PRINT OPTIONS",
            style: TextStyle(
                color: SalesPosColors.shellTextMuted,
                fontSize: SalesPosStyles.fontCaption,
                fontWeight: FontWeight.w700,
                letterSpacing: 0)),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: SalesPosColors.bodyPanelBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: SalesPosColors.bodyBorder),
          ),
          child: Row(
            children: [
              const Icon(Icons.file_copy_outlined,
                  color: SalesPosColors.bodyTextMain, size: 18),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Number of copies",
                          style: TextStyle(
                              color: SalesPosColors.bodyTextMain,
                              fontSize: SalesPosStyles.fontLabel,
                              fontWeight: FontWeight.w700)),
                      Text(_copySubtitle(),
                          style: const TextStyle(
                              color: SalesPosColors.shellTextMuted,
                              fontSize: SalesPosStyles.fontCaption)),
                    ]),
              ),
              _CopyStepper(
                value: _copies,
                onChanged: (v) {
                  setState(() {
                    _copies = v;
                    if (_copies == 1) _duplicateStamp = false;
                  });
                  widget.invoiceCtrl.updatePrintOptions(
                    copies: _copies,
                    duplicate: _duplicateStamp,
                    useDriverSettings: _useDriverSettings,
                    colorMode: _printColorMode,
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: SalesPosColors.bodyPanelBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: SalesPosColors.bodyBorder),
          ),
          child: Row(
            children: [
              const Icon(Icons.approval_outlined,
                  color: SalesPosColors.bodyTextMain, size: 18),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Mark as DUPLICATE",
                          style: TextStyle(
                              color: SalesPosColors.bodyTextMain,
                              fontSize: SalesPosStyles.fontLabel,
                              fontWeight: FontWeight.w700)),
                      Text(
                          _copies > 1
                              ? "Marks second and later copies"
                              : "Available when copies are 2 or more",
                          style: const TextStyle(
                              color: SalesPosColors.shellTextMuted,
                              fontSize: SalesPosStyles.fontCaption)),
                    ]),
              ),
              Switch(
                value: _duplicateStamp,
                onChanged: _copies > 1
                    ? (v) {
                        setState(() => _duplicateStamp = v);
                        widget.invoiceCtrl.updatePrintOptions(
                          copies: _copies,
                          duplicate: _duplicateStamp,
                          useDriverSettings: _useDriverSettings,
                          colorMode: _printColorMode,
                        );
                      }
                    : null,
                activeThumbColor: SalesPosColors.brandGold,
                inactiveThumbColor: SalesPosColors.shellTextMuted,
                inactiveTrackColor: SalesPosColors.bodyBorder,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: SalesPosColors.bodyPanelBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: SalesPosColors.bodyBorder),
          ),
          child: Row(
            children: [
              const Icon(Icons.invert_colors_rounded,
                  color: SalesPosColors.bodyTextMain, size: 18),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Print Mode",
                          style: TextStyle(
                              color: SalesPosColors.bodyTextMain,
                              fontSize: SalesPosStyles.fontLabel,
                              fontWeight: FontWeight.w700)),
                      Text("Choose colour or black & white output",
                          style: TextStyle(
                              color: SalesPosColors.shellTextMuted,
                              fontSize: SalesPosStyles.fontCaption)),
                    ]),
              ),
              _PrintModeSelector(
                value: _printColorMode,
                onChanged: (value) {
                  setState(() => _printColorMode = value);
                  widget.invoiceCtrl.updatePrintOptions(
                    copies: _copies,
                    duplicate: _duplicateStamp,
                    useDriverSettings: _useDriverSettings,
                    colorMode: value,
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          decoration: BoxDecoration(
            color: SalesPosColors.bodyPanelBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: SalesPosColors.bodyBorder),
          ),
          child: Row(
            children: [
              const Icon(Icons.settings_applications_rounded,
                  color: SalesPosColors.bodyTextMain, size: 18),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text("Printer Driver Settings",
                          style: TextStyle(
                              color: SalesPosColors.bodyTextMain,
                              fontSize: SalesPosStyles.fontLabel,
                              fontWeight: FontWeight.w700)),
                      Text("Use saved duplex, paper tray and printer defaults",
                          style: TextStyle(
                              color: SalesPosColors.shellTextMuted,
                              fontSize: SalesPosStyles.fontCaption)),
                    ]),
              ),
              Switch(
                value: _useDriverSettings,
                onChanged: (v) {
                  setState(() => _useDriverSettings = v);
                  widget.invoiceCtrl.updatePrintOptions(
                    copies: _copies,
                    duplicate: _duplicateStamp,
                    useDriverSettings: _useDriverSettings,
                    colorMode: _printColorMode,
                  );
                },
                activeThumbColor: SalesPosColors.brandGold,
                inactiveThumbColor: SalesPosColors.shellTextMuted,
                inactiveTrackColor: SalesPosColors.bodyBorder,
              ),
            ],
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

class _FormatOptionCard extends StatelessWidget {
  final PrintFormat format;
  final bool isSelected;
  final VoidCallback onTap;

  const _FormatOptionCard({
    required this.format,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? SalesPosColors.brandGold.withValues(alpha: 0.10)
              : SalesPosColors.bodyPanelBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? SalesPosColors.brandGold
                : SalesPosColors.bodyBorder,
            width: isSelected ? 1.5 : 1.0,
          ),
          // Premium Selection Shadow added
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: SalesPosColors.brandGold.withValues(alpha: 0.15),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(format.icon,
                color: isSelected
                    ? SalesPosColors.brandGold
                    : SalesPosColors.shellTextMuted,
                size: 24),
            const SizedBox(height: 6),
            Text(
              format.label,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isSelected
                    ? SalesPosColors.brandGold
                    : SalesPosColors.shellTextMuted,
                fontSize: SalesPosStyles.fontCaption,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                height: 1.3,
              ),
            ),
            if (isSelected) ...[
              const SizedBox(height: 4),
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: SalesPosColors.brandGold,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PaperSizeThumbnail extends StatelessWidget {
  final PrintFormat format;

  const _PaperSizeThumbnail({super.key, required this.format});

  @override
  Widget build(BuildContext context) {
    double width, height;
    switch (format) {
      case PrintFormat.a4:
        width = 56;
        height = 79;
        break;
      case PrintFormat.thermal3inch:
        width = 28;
        height = 90;
        break;
      case PrintFormat.thermal2inch:
        width = 20;
        height = 90;
        break;
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(3),
            border: Border.all(
                color: SalesPosColors.brandGold.withValues(alpha: 0.6),
                width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(2, 3),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(3),
            child: Column(
              children: List.generate(
                format == PrintFormat.a4 ? 6 : 8,
                (i) => Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Container(
                    height: 2,
                    width: i == 0
                        ? double.infinity
                        : (i % 3 == 0 ? width * 0.5 : width * 0.8),
                    color: i == 0
                        ? Colors.black.withValues(alpha: 0.7)
                        : Colors.grey.withValues(alpha: 0.3),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          format.subtitle.split(' - ').first.trim(),
          style: const TextStyle(
              color: SalesPosColors.shellTextMuted,
              fontSize: SalesPosStyles.fontCaption),
        ),
      ],
    );
  }
}

class _PrintModeSelector extends StatelessWidget {
  const _PrintModeSelector({
    required this.value,
    required this.onChanged,
  });

  final LotusPrintColorMode value;
  final ValueChanged<LotusPrintColorMode> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: SalesPosColors.shellBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SalesPosColors.shellBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PrintModeOption(
            label: 'Colour',
            icon: Icons.palette_rounded,
            selected: value == LotusPrintColorMode.color,
            onTap: () => onChanged(LotusPrintColorMode.color),
          ),
          _PrintModeOption(
            label: 'B&W',
            icon: Icons.contrast_rounded,
            selected: value == LotusPrintColorMode.blackAndWhite,
            onTap: () => onChanged(LotusPrintColorMode.blackAndWhite),
          ),
        ],
      ),
    );
  }
}

class _PrintModeOption extends StatelessWidget {
  const _PrintModeOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 9),
        decoration: BoxDecoration(
          color: selected ? SalesPosColors.brandGold : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              size: 14,
              color: selected ? Colors.black : SalesPosColors.shellTextMuted,
            ),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                color: selected ? Colors.black : SalesPosColors.shellTextMuted,
                fontSize: SalesPosStyles.fontCaption,
                fontWeight: FontWeight.w900,
                letterSpacing: 0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CopyStepper extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const _CopyStepper({required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepBtn(
          icon: Icons.remove,
          onTap: value > 1 ? () => onChanged(value - 1) : null,
        ),
        SizedBox(
          width: 36,
          child: Text(
            value.toString(),
            textAlign: TextAlign.center,
            // Selection text uses brand gold and a larger font.
            style: const TextStyle(
                color: SalesPosColors.brandGold,
                fontSize: SalesPosStyles.fontTitle,
                fontWeight: FontWeight.w900),
          ),
        ),
        _StepBtn(
          icon: Icons.add,
          onTap: value < 5 ? () => onChanged(value + 1) : null,
        ),
      ],
    );
  }
}

class _StepBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _StepBtn({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          color: enabled
              ? SalesPosColors.brandGold.withValues(alpha: 0.12)
              : SalesPosColors.bodyBorder.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: enabled
                ? SalesPosColors.brandGold.withValues(alpha: 0.40)
                : SalesPosColors.bodyBorder,
          ),
        ),
        child: Icon(icon,
            size: 16,
            color: enabled
                ? SalesPosColors.brandGold
                : SalesPosColors.shellTextMuted),
      ),
    );
  }
}

class _GoldDivider extends StatelessWidget {
  const _GoldDivider();

  @override
  Widget build(BuildContext context) => Container(
        height: 1.5,
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            SalesPosColors.brandGold.withValues(alpha: 0.03),
            SalesPosColors.brandGold.withValues(alpha: 0.30),
            SalesPosColors.brandGold.withValues(alpha: 0.03),
          ]),
        ),
      );
}
