part of '../customer_metal_purchase_invoice_preview_screen.dart';

extension _PrintControls on _CustomerMetalPurchaseInvoicePreviewScreenState {
  Widget _printControlsSection() {
    final copies = _printCopies;
    final duplicateEnabled = _includeDuplicateStamp;
    final useDriverSettings = _usePrinterDriverSettings;
    final colorMode = _printColorMode;
    final totalPages = LotusPdfPageCounter.tryCountPages(_pdfBytes);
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
            color: PurchaseEntryColors.shellMuted,
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 10),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: PurchaseEntryColors.shellPanel,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.32),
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
                      color: PurchaseEntryColors.purchaseAccent.withValues(
                        alpha: 0.12,
                      ),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: PurchaseEntryColors.purchaseAccent.withValues(
                          alpha: 0.28,
                        ),
                      ),
                    ),
                    child: const Icon(
                      Icons.print_rounded,
                      color: PurchaseEntryColors.purchaseAccent,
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
                            color: PurchaseEntryColors.shellTitle,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _printRunSummary(
                            copies: copies,
                            totalPages: totalPages,
                          ),
                          style: const TextStyle(
                            color: PurchaseEntryColors.shellMuted,
                            fontSize: 11,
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
              const Divider(color: PurchaseEntryColors.shellBorder, height: 24),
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
                    _updatePrintOptions(
                      copies: copies - 1,
                      duplicate: duplicateEnabled,
                      useDriverSettings: useDriverSettings,
                      colorMode: colorMode,
                    );
                  },
                  onIncrease: () {
                    if (!canIncrease) return;
                    _updatePrintOptions(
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
                      ? (value) => _updatePrintOptions(
                            copies: copies,
                            duplicate: value,
                            useDriverSettings: useDriverSettings,
                            colorMode: colorMode,
                          )
                      : null,
                  activeThumbColor: PurchaseEntryColors.purchaseAccent,
                  activeTrackColor: PurchaseEntryColors.purchaseAccent
                      .withValues(alpha: 0.32),
                  inactiveThumbColor: PurchaseEntryColors.shellMuted,
                  inactiveTrackColor: PurchaseEntryColors.shellBg,
                ),
              ),
              const SizedBox(height: 10),
              _PrintControlSurface(
                icon: Icons.invert_colors_rounded,
                title: 'Print Mode',
                subtitle: 'Choose colour or grayscale output',
                trailing: _PrintModeSelector(
                  value: colorMode,
                  onChanged: (value) => _updatePrintOptions(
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
                  onChanged: (value) => _updatePrintOptions(
                    copies: copies,
                    duplicate: duplicateEnabled,
                    useDriverSettings: value,
                    colorMode: colorMode,
                  ),
                  activeThumbColor: PurchaseEntryColors.purchaseAccent,
                  activeTrackColor: PurchaseEntryColors.purchaseAccent
                      .withValues(alpha: 0.32),
                  inactiveThumbColor: PurchaseEntryColors.shellMuted,
                  inactiveTrackColor: PurchaseEntryColors.shellBg,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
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
                      icon: Icons.description_rounded,
                      label: _formatShortName(_selectedFormat),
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
