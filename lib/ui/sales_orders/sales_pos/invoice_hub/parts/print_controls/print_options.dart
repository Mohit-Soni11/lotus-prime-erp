part of '../../../pos_invoice_preview_screen.dart';

extension _PrintOptions on _PosInvoicePreviewScreenState {
  Widget _buildDueDateSection() {
    final hasDue =
        (_invCtrl.invoice?.balanceDue ?? 0) > RupeePrecision.tolerance;
    if (!hasDue) return const SizedBox();

    final dueDate = _invCtrl.dueDate;
    final dueDateLabel = dueDate != null
        ? '${dueDate.day.toString().padLeft(2, '0')}/${dueDate.month.toString().padLeft(2, '0')}/${dueDate.year}'
        : 'Select a due date';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'PAYMENT TERMS',
          style: TextStyle(
            color: SalesPosColors.shellTextMuted,
            fontSize: SalesPosStyles.fontCaption,
            fontWeight: FontWeight.w800,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 10),
        GestureDetector(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate:
                  dueDate ?? DateTime.now().add(const Duration(days: 7)),
              firstDate: DateTime.now(),
              lastDate: DateTime.now().add(const Duration(days: 365)),
              builder: (context, child) => Theme(
                data: Theme.of(context).copyWith(
                  colorScheme: const ColorScheme.dark(
                    primary: SalesPosColors.brandGold,
                    onPrimary: Colors.black,
                    surface: SalesPosColors.shellPanelBg,
                    onSurface: SalesPosColors.shellTextTitle,
                  ),
                ),
                child: child!,
              ),
            );
            if (picked != null) {
              await _invCtrl.setDueDate(picked);
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: SalesPosColors.shellPanelBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: dueDate != null
                    ? SalesPosColors.brandGold
                    : SalesPosColors.shellBorder,
                width: dueDate != null ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  color: dueDate != null
                      ? SalesPosColors.brandGold
                      : SalesPosColors.shellTextMuted,
                  size: 18,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Payment Due By',
                        style: TextStyle(
                          color: SalesPosColors.shellTextMuted,
                          fontSize: SalesPosStyles.fontCaption,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        dueDateLabel,
                        style: TextStyle(
                          color: dueDate != null
                              ? SalesPosColors.brandGold
                              : SalesPosColors.shellTextTitle,
                          fontSize: SalesPosStyles.fontLabel,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                if (dueDate != null)
                  GestureDetector(
                    onTap: () => _invCtrl.setDueDate(null),
                    child: const Icon(
                      Icons.close_rounded,
                      color: SalesPosColors.shellTextMuted,
                      size: 18,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  String _printRunSummary({
    required int copies,
    required int? totalPages,
  }) {
    final copyLabel = LotusPdfPageCounter.copyLabel(copies);
    if (totalPages == null) return '$copyLabel selected';
    return '$copyLabel selected - ${LotusPdfPageCounter.pageLabel(totalPages)} to print';
  }

  String _copyControlSubtitle({
    required int? totalPages,
    required int? pagesPerCopy,
  }) {
    if (totalPages == null || pagesPerCopy == null) {
      return 'Maximum 5 copies per print run';
    }
    return '${LotusPdfPageCounter.pageLabel(pagesPerCopy)} per copy - ${LotusPdfPageCounter.pageLabel(totalPages)} total';
  }

  Widget _buildPrintOptions() {
    final copies = _invCtrl.printCopies;
    final duplicateEnabled = _invCtrl.includeDuplicateStamp;
    final useDriverSettings = _invCtrl.usePrinterDriverSettings;
    final colorMode = _invCtrl.printColorMode;
    final totalPages = LotusPdfPageCounter.tryCountPages(_invCtrl.pdfBytes);
    final pagesPerCopy = LotusPdfPageCounter.pagesPerCopy(
      totalPages: totalPages,
      copies: copies,
    );
    final canDecrease = copies > 1;
    final canIncrease = copies < 5;
    final canMarkDuplicate = copies > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'PRINT CONTROLS',
          style: TextStyle(
            color: SalesPosColors.shellTextMuted,
            fontSize: SalesPosStyles.fontCaption,
            fontWeight: FontWeight.w800,
            letterSpacing: 0,
          ),
        ),
        const SizedBox(height: 10),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: SalesPosColors.shellPanelBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: SalesPosColors.brandGold.withValues(alpha: 0.32),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: SalesPosColors.brandGold.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: SalesPosColors.brandGold.withValues(alpha: 0.28),
                      ),
                    ),
                    child: const Icon(
                      Icons.print_rounded,
                      color: SalesPosColors.brandGold,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Print Run',
                          style: TextStyle(
                            color: SalesPosColors.shellTextTitle,
                            fontSize: SalesPosStyles.fontLabel,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _printRunSummary(
                            copies: copies,
                            totalPages: totalPages,
                          ),
                          style: const TextStyle(
                            color: SalesPosColors.shellTextMuted,
                            fontSize: SalesPosStyles.fontCaption,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _PrintStatusBadge(
                    label: duplicateEnabled ? 'Duplicate On' : 'Original',
                    isActive: duplicateEnabled,
                  ),
                ],
              ),
              const Divider(color: SalesPosColors.shellBorder, height: 24),
              _PrintControlSurface(
                icon: Icons.copy_all_rounded,
                title: 'Copies',
                subtitle: _copyControlSubtitle(
                  totalPages: totalPages,
                  pagesPerCopy: pagesPerCopy,
                ),
                trailing: _CopyStepper(
                  value: copies,
                  canDecrease: canDecrease,
                  canIncrease: canIncrease,
                  onDecrease: () {
                    if (!canDecrease) return;
                    _invCtrl.updatePrintOptions(
                      copies: copies - 1,
                      duplicate: duplicateEnabled,
                      useDriverSettings: useDriverSettings,
                      colorMode: colorMode,
                    );
                  },
                  onIncrease: () {
                    if (!canIncrease) return;
                    _invCtrl.updatePrintOptions(
                      copies: copies + 1,
                      duplicate: duplicateEnabled,
                      useDriverSettings: useDriverSettings,
                      colorMode: colorMode,
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              _PrintControlSurface(
                icon: Icons.verified_user_rounded,
                title: 'Duplicate Mark',
                subtitle: canMarkDuplicate
                    ? 'Stamp second and later copies only'
                    : 'Available when copies are 2 or more',
                trailing: Switch(
                  value: duplicateEnabled,
                  onChanged: canMarkDuplicate
                      ? (value) => _invCtrl.updatePrintOptions(
                            copies: copies,
                            duplicate: value,
                            useDriverSettings: useDriverSettings,
                            colorMode: colorMode,
                          )
                      : null,
                  activeThumbColor: SalesPosColors.brandGold,
                  activeTrackColor:
                      SalesPosColors.brandGold.withValues(alpha: 0.32),
                  inactiveThumbColor: SalesPosColors.shellTextMuted,
                  inactiveTrackColor: SalesPosColors.shellBg,
                ),
              ),
              const SizedBox(height: 10),
              _PrintControlSurface(
                icon: Icons.invert_colors_rounded,
                title: 'Print Mode',
                subtitle: 'Choose colour or grayscale output',
                trailing: _PrintModeSelector(
                  value: colorMode,
                  onChanged: (value) => _invCtrl.updatePrintOptions(
                    copies: copies,
                    duplicate: duplicateEnabled,
                    useDriverSettings: useDriverSettings,
                    colorMode: value,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _PrintControlSurface(
                icon: Icons.settings_applications_rounded,
                title: 'Printer Driver Settings',
                subtitle: 'Use saved duplex, paper tray and printer defaults',
                trailing: Switch(
                  value: useDriverSettings,
                  onChanged: (value) => _invCtrl.updatePrintOptions(
                    copies: copies,
                    duplicate: duplicateEnabled,
                    useDriverSettings: value,
                    colorMode: colorMode,
                  ),
                  activeThumbColor: SalesPosColors.brandGold,
                  activeTrackColor:
                      SalesPosColors.brandGold.withValues(alpha: 0.32),
                  inactiveThumbColor: SalesPosColors.shellTextMuted,
                  inactiveTrackColor: SalesPosColors.shellBg,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _PrintMetaPill(
                      icon: Icons.description_rounded,
                      label: _formatShortName(_invCtrl.selectedFormat),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PrintMetaPill(
                      icon: Icons.layers_rounded,
                      label: pagesPerCopy == null
                          ? (copies == 1 ? 'Single copy' : '$copies copies')
                          : '${LotusPdfPageCounter.pageLabel(pagesPerCopy)}/copy',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PrintMetaPill(
                      icon: duplicateEnabled
                          ? Icons.verified_rounded
                          : Icons.lock_open_rounded,
                      label: duplicateEnabled ? 'Stamped' : 'Clean',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PrintMetaPill(
                      icon: colorMode == LotusPrintColorMode.color
                          ? Icons.palette_rounded
                          : Icons.contrast_rounded,
                      label: colorMode == LotusPrintColorMode.color
                          ? 'Colour'
                          : 'B&W',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PrintMetaPill(
                      icon: useDriverSettings
                          ? Icons.settings_rounded
                          : Icons.straighten_rounded,
                      label: useDriverSettings ? 'Driver' : 'App size',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
