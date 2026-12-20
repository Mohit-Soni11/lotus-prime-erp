part of 'booking_invoice_command_panel.dart';

class _PrintControlsSection extends StatelessWidget {
  const _PrintControlsSection({required this.controller});

  final BookingInvoicePreviewController controller;

  @override
  Widget build(BuildContext context) {
    final copies = controller.printCopies;
    final duplicateEnabled = controller.includeDuplicateStamp;
    final useDriverSettings = controller.usePrinterDriverSettings;
    final colorMode = controller.printColorMode;
    final canDecrease = copies > 1;
    final canIncrease = copies < 5;
    final canMarkDuplicate = copies > 1;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _ShellSectionLabel('PRINT CONTROLS'),
        const SizedBox(height: 10),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: BookingAdvanceColors.shellPanelBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: BookingAdvanceColors.brandGold.withValues(alpha: 0.32),
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  const _PrintIconTile(),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Print Run',
                          style: TextStyle(
                            color: BookingAdvanceColors.shellTextTitle,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          copies == 1 ? 'Single copy' : '$copies copies',
                          style: const TextStyle(
                            color: BookingAdvanceColors.shellTextMuted,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _StatusBadge(
                    label: duplicateEnabled ? 'Duplicate On' : 'Original',
                    active: duplicateEnabled,
                  ),
                ],
              ),
              const Divider(
                color: BookingAdvanceColors.shellBorder,
                height: 24,
              ),
              _PrintControlSurface(
                icon: Icons.copy_all_rounded,
                title: 'Copies',
                subtitle: 'Maximum 5 copies per print run',
                trailing: _CopyStepper(
                  value: copies,
                  canDecrease: canDecrease,
                  canIncrease: canIncrease,
                  onDecrease: () => controller.updatePrintOptions(
                    copies: copies - 1,
                  ),
                  onIncrease: () => controller.updatePrintOptions(
                    copies: copies + 1,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _PrintControlSurface(
                icon: Icons.verified_user_rounded,
                title: 'Duplicate Mark',
                subtitle: canMarkDuplicate
                    ? 'Stamp second and later copies'
                    : 'Available from 2 copies',
                trailing: Switch(
                  value: duplicateEnabled,
                  onChanged: canMarkDuplicate
                      ? (value) => controller.updatePrintOptions(
                            duplicate: value,
                          )
                      : null,
                  activeThumbColor: BookingAdvanceColors.brandGold,
                  activeTrackColor:
                      BookingAdvanceColors.brandGold.withValues(alpha: 0.32),
                  inactiveThumbColor: BookingAdvanceColors.shellTextMuted,
                  inactiveTrackColor: BookingAdvanceColors.shellBg,
                ),
              ),
              const SizedBox(height: 10),
              _PrintControlSurface(
                icon: Icons.invert_colors_rounded,
                title: 'Print Mode',
                subtitle: 'Choose colour or grayscale output',
                trailing: _PrintModeSelector(
                  value: colorMode,
                  onChanged: (value) => controller.updatePrintOptions(
                    colorMode: value,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              _PrintControlSurface(
                icon: Icons.settings_applications_rounded,
                title: 'Printer Driver Settings',
                subtitle: 'Use saved paper, tray and printer defaults',
                trailing: Switch(
                  value: useDriverSettings,
                  onChanged: (value) => controller.updatePrintOptions(
                    useDriverSettings: value,
                  ),
                  activeThumbColor: BookingAdvanceColors.brandGold,
                  activeTrackColor:
                      BookingAdvanceColors.brandGold.withValues(alpha: 0.32),
                  inactiveThumbColor: BookingAdvanceColors.shellTextMuted,
                  inactiveTrackColor: BookingAdvanceColors.shellBg,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _MetaPill(
                      icon: Icons.description_rounded,
                      label: _formatShortName(controller.selectedFormat),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MetaPill(
                      icon: Icons.layers_rounded,
                      label: copies == 1 ? '1 copy' : '$copies copies',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _MetaPill(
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
                    child: _MetaPill(
                      icon: duplicateEnabled
                          ? Icons.verified_rounded
                          : Icons.lock_open_rounded,
                      label: duplicateEnabled ? 'Stamped' : 'Clean',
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
