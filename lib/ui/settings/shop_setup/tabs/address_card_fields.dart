part of 'address_card_tab.dart';

// ==========================================
// --- EXTRACTED WIDGETS ---
// ==========================================

class _PageHeader extends StatelessWidget {
  const _PageHeader();

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(AddressStrings.pageTitle,
                  style: GoogleFonts.manrope(
                      fontSize: AddressStyles.szPageTitle,
                      fontWeight: FontWeight.w800,
                      color: AddressColors.surfaceWhite,
                      letterSpacing: 0)),
              const SizedBox(height: 4),
              Text(AddressStrings.pageSub,
                  style: GoogleFonts.inter(
                      fontSize: AddressStyles.szPageSub,
                      color: AddressColors.textWhite70)),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
              color: AddressColors.statusActiveBg,
              borderRadius: BorderRadius.circular(AddressStyles.rStatusPill),
              border: Border.all(color: AddressColors.statusActiveText30)),
          child: Row(
            children: [
              const Icon(AddressIcons.city,
                  size: 16, color: AddressColors.statusActiveText),
              const SizedBox(width: 8),
              Text(AddressStrings.statusActive,
                  style: GoogleFonts.inter(
                      color: AddressColors.statusActiveText,
                      fontWeight: FontWeight.w700,
                      fontSize: 11)),
            ],
          ),
        )
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool isLocked;
  final bool isSaving;
  final VoidCallback onToggle;

  const _SectionHeader(
      {required this.title,
      required this.icon,
      required this.isLocked,
      required this.isSaving,
      required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: AddressColors.goldAccent10,
                    borderRadius:
                        BorderRadius.circular(AddressStyles.rHeaderIcon)),
                child: Icon(icon, color: AddressColors.goldAccent, size: 22)),
            const SizedBox(width: 12),
            Text(title,
                style: GoogleFonts.manrope(
                    fontSize: AddressStyles.szSectionTitle,
                    fontWeight: FontWeight.w700,
                    color: AddressColors.textDark)),
          ],
        ),
        Material(
          color: AddressColors.transparent,
          child: InkWell(
            onTap: isSaving ? null : onToggle,
            borderRadius: BorderRadius.circular(AddressStyles.rStatusPill),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                  color: isLocked
                      ? AddressColors.inputBgLocked
                      : AddressColors.statusActiveBg,
                  borderRadius:
                      BorderRadius.circular(AddressStyles.rStatusPill),
                  border: Border.all(
                      color: isLocked
                          ? AddressColors.textHint30
                          : AddressColors.statusActiveText30)),
              child: Row(
                children: [
                  if (isSaving)
                    const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AddressColors.statusActiveText))
                  else
                    Icon(
                        isLocked
                            ? AddressIcons.lockOutline
                            : AddressIcons.checkCircleOutline,
                        size: 16,
                        color: isLocked
                            ? AddressColors.textMuted
                            : AddressColors.statusActiveText),
                  const SizedBox(width: 6),
                  Text(
                      isSaving
                          ? AddressStrings.lblSaving
                          : (isLocked
                              ? AddressStrings.lblLocked
                              : AddressStrings.lblSave),
                      style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: isLocked
                              ? AddressColors.textMuted
                              : AddressColors.statusActiveText)),
                ],
              ),
            ),
          ),
        )
      ],
    );
  }
}

class SmartInput extends StatelessWidget {
  final String label;
  final String hint;
  final IconData icon;
  final Color? brandColor;
  final TextEditingController ctrl;
  final bool isLocked;
  final bool isRequired;
  final bool isDigitsOnly;
  final TextInputType inputType;
  final int? maxLength;
  final FocusNode? focusNode;
  final FocusNode? nextFocus;

  const SmartInput({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    this.brandColor,
    required this.ctrl,
    required this.isLocked,
    this.isRequired = false,
    this.isDigitsOnly = false,
    this.inputType = TextInputType.text,
    this.maxLength,
    this.focusNode,
    this.nextFocus,
  });

  @override
  Widget build(BuildContext context) {
    final formatters = <TextInputFormatter>[
      if (maxLength != null) LengthLimitingTextInputFormatter(maxLength),
      if (isDigitsOnly) FilteringTextInputFormatter.digitsOnly,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label,
                style: GoogleFonts.manrope(
                    fontSize: AddressStyles.szFieldLabel,
                    fontWeight: FontWeight.w700,
                    color: AddressColors.textBody)),
            if (isRequired)
              const Text(" *",
                  style: TextStyle(
                      color: AddressColors.mandatoryStar,
                      fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 8),
        ListenableBuilder(
            listenable: Listenable.merge([focusNode, ctrl]),
            builder: (context, _) {
              final hasFocus = focusNode?.hasFocus ?? false;
              BoxDecoration boxDecoration = (!isLocked && hasFocus)
                  ? AddressStyles.activeInputDecoration
                  : AddressStyles.inputDecoration(isLocked);
              Color iconColor = hasFocus
                  ? AddressColors.goldAccent
                  : (ctrl.text.isNotEmpty
                      ? (brandColor ?? AddressColors.iconSuccessDefault)
                      : AddressColors.textHint);

              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                height: AddressStyles.hInputField,
                decoration: boxDecoration,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Icon(icon,
                            key: ValueKey(iconColor),
                            size: 20,
                            color: iconColor)),
                    const SizedBox(width: 12),
                    Container(
                        width: 1, height: 24, color: AddressColors.borderLight),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: ctrl,
                        focusNode: focusNode,
                        readOnly: isLocked,
                        keyboardType: inputType,
                        inputFormatters: formatters,
                        style: GoogleFonts.manrope(
                            fontSize: AddressStyles.szFieldText,
                            fontWeight: FontWeight.w700,
                            color: AddressColors.textDark),
                        textInputAction: nextFocus != null
                            ? TextInputAction.next
                            : TextInputAction.done,
                        onFieldSubmitted: (_) {
                          if (nextFocus != null) {
                            FocusScope.of(context).requestFocus(nextFocus);
                          }
                        },
                        decoration: InputDecoration(
                            border: InputBorder.none,
                            counterText: "",
                            hintText: hint,
                            hintStyle: GoogleFonts.inter(
                                color: AddressColors.textHint,
                                fontSize: AddressStyles.szFieldHint),
                            contentPadding: const EdgeInsets.only(bottom: 2)),
                      ),
                    )
                  ],
                ),
              );
            }),
      ],
    );
  }
}

class _KeyboardChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool isDisabled;
  final FocusNode focusNode;
  final FocusNode? nextFocus;
  final FocusNode? prevFocus;
  final VoidCallback onSelect;

  const _KeyboardChip(
      {required this.label,
      required this.isSelected,
      required this.isDisabled,
      required this.focusNode,
      this.nextFocus,
      this.prevFocus,
      required this.onSelect});

  @override
  Widget build(BuildContext context) {
    final (icon, color) = switch (label) {
      AddressStrings.typeHeadOffice => (
          AddressIcons.typeHead,
          AddressColors.brandCity
        ),
      AddressStrings.typeBranchOffice => (
          AddressIcons.typeBranch,
          AddressColors.brandLocation
        ),
      _ => (AddressIcons.typeWarehouse, AddressColors.brandState),
    };

    return Focus(
      focusNode: focusNode,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          if (event.logicalKey == LogicalKeyboardKey.arrowRight) {
            if (nextFocus != null) nextFocus!.requestFocus();
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.arrowLeft) {
            if (prevFocus != null) prevFocus!.requestFocus();
            return KeyEventResult.handled;
          }
          if (event.logicalKey == LogicalKeyboardKey.enter ||
              event.logicalKey == LogicalKeyboardKey.space) {
            onSelect();
            return KeyEventResult.handled;
          }
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: isDisabled
            ? null
            : () {
                focusNode.requestFocus();
                onSelect();
              },
        child: ListenableBuilder(
            listenable: focusNode,
            builder: (context, _) {
              final isFocused = focusNode.hasFocus;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 4),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected
                      ? color.withValues(alpha: 0.1)
                      : AddressColors.inputBg,
                  border: Border.all(
                      color: isFocused
                          ? AddressColors.goldAccent
                          : (isSelected ? color : AddressColors.borderLight),
                      width: isFocused ? 2 : (isSelected ? 1.5 : 1)),
                  borderRadius: BorderRadius.circular(AddressStyles.rChip),
                  boxShadow: isFocused
                      ? const [
                          BoxShadow(
                              color: AddressColors.goldAccent20,
                              blurRadius: 8,
                              offset: Offset(0, 2))
                        ]
                      : [],
                ),
                child: Opacity(
                  opacity: isDisabled ? 0.6 : 1.0,
                  child: Column(
                    children: [
                      Icon(icon,
                          size: 18,
                          color: isSelected ? color : AddressColors.textMuted),
                      const SizedBox(height: 4),
                      Text(label,
                          style: GoogleFonts.inter(
                              fontSize: AddressStyles.szChipText,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? AddressColors.textDark
                                  : AddressColors.textBody),
                          textAlign: TextAlign.center)
                    ],
                  ),
                ),
              );
            }),
      ),
    );
  }
}
