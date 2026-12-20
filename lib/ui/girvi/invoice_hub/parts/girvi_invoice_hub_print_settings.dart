part of '../girvi_invoice_hub_screen.dart';

extension _GirviInvoiceHubPrintSettings on _GirviInvoiceHubScreenState {
  Widget _buildPrintOptions() {
    final copies = _controller.printCopies;
    final duplicateEnabled = _controller.includeDuplicateStamp;
    final useDriverSettings = _controller.usePrinterDriverSettings;
    final colorMode = _controller.printColorMode;
    final totalPages = LotusPdfPageCounter.tryCountPages(_controller.pdfBytes);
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
        _panelLabel('PRINT CONTROLS'),
        const SizedBox(height: 10),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: GirviColors.shellPanelBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: GirviColors.brandGold.withValues(alpha: 0.32),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _GirviPrintControlSurface(
                icon: Icons.print_rounded,
                title: 'Print Run',
                subtitle: _printRunSummary(
                  copies: copies,
                  totalPages: totalPages,
                ),
                trailing: _GirviPrintStatusBadge(
                  label: duplicateEnabled ? 'Duplicate' : 'Original',
                  isActive: duplicateEnabled,
                ),
              ),
              const SizedBox(height: 10),
              _GirviPrintControlSurface(
                icon: Icons.copy_all_rounded,
                title: 'Copies',
                subtitle: _copyControlSubtitle(
                  totalPages: totalPages,
                  pagesPerCopy: pagesPerCopy,
                ),
                trailing: _GirviCopyStepper(
                  value: copies,
                  canDecrease: canDecrease,
                  canIncrease: canIncrease,
                  onDecrease: () => _controller.updatePrintOptions(
                    copies: copies - 1,
                    duplicate: duplicateEnabled,
                  ),
                  onIncrease: () => _controller.updatePrintOptions(
                    copies: copies + 1,
                    duplicate: duplicateEnabled,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _GirviPrintControlSurface(
                icon: Icons.verified_user_rounded,
                title: 'Duplicate Mark',
                subtitle: canMarkDuplicate
                    ? 'Mark additional copies as duplicate'
                    : 'Available when copies are 2 or more',
                trailing: Switch(
                  value: duplicateEnabled,
                  onChanged: canMarkDuplicate
                      ? (value) => _controller.updatePrintOptions(
                            copies: copies,
                            duplicate: value,
                          )
                      : null,
                  activeThumbColor: GirviColors.brandGold,
                ),
              ),
              const SizedBox(height: 10),
              _GirviPrintControlSurface(
                icon: Icons.invert_colors_rounded,
                title: 'Print Mode',
                subtitle: 'Choose colour or grayscale output',
                trailing: _GirviPrintModeSelector(
                  value: colorMode,
                  onChanged: (value) => _controller.updatePrintOptions(
                    copies: copies,
                    duplicate: duplicateEnabled,
                    colorMode: value,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _GirviPrintControlSurface(
                icon: Icons.settings_applications_rounded,
                title: 'Printer Driver Settings',
                subtitle: 'Use saved duplex, paper tray and printer defaults',
                trailing: Switch(
                  value: useDriverSettings,
                  onChanged: (value) => _controller.updatePrintOptions(
                    copies: copies,
                    duplicate: duplicateEnabled,
                    useDriverSettings: value,
                  ),
                  activeThumbColor: GirviColors.brandGold,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _GirviPrintMetaPill(
                      icon: Icons.description_outlined,
                      label: _formatShortName(_controller.selectedFormat),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _GirviPrintMetaPill(
                      icon: Icons.layers_rounded,
                      label: totalPages == null
                          ? 'Counting pages'
                          : LotusPdfPageCounter.pageLabel(totalPages),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _GirviPrintMetaPill(
                      icon: Icons.palette_rounded,
                      label: colorMode.label,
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

  Widget _buildErrorNotice(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: GirviColors.dangerBg,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: GirviColors.dangerBorder),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: GirviColors.danger,
            size: 17,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: GoogleFonts.inter(
                color: GirviColors.danger,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _panelLabel(String label) {
    return Text(
      label,
      style: GoogleFonts.inter(
        color: GirviColors.shellTextMuted,
        fontSize: 12.5,
        fontWeight: FontWeight.w900,
        letterSpacing: 1.1,
      ),
    );
  }
}
