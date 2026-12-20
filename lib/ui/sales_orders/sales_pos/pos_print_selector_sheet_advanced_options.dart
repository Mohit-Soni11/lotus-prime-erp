part of 'pos_print_selector_sheet.dart';

extension _PosPrintSelectorSheetAdvancedOptions on _PosPrintSelectorSheetState {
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
                  _updateView(() {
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
                        _updateView(() => _duplicateStamp = v);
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
                  _updateView(() => _printColorMode = value);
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
                  _updateView(() => _useDriverSettings = v);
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
}
