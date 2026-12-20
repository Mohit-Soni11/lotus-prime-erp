part of '../new_girvi_screen.dart';

class _LedgerTextCell extends StatelessWidget {
  const _LedgerTextCell({
    required this.width,
    required this.controller,
    required this.hint,
    this.focusNode,
    this.keyboardType,
    this.inputFormatters,
    this.validator,
    this.textAlign = TextAlign.left,
  });

  final double width;
  final TextEditingController controller;
  final FocusNode? focusNode;
  final String hint;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  final TextAlign textAlign;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: 36,
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        validator: validator,
        textAlign: textAlign,
        textAlignVertical: TextAlignVertical.center,
        style: GirviStyles.fieldInput.copyWith(
          color: GirviColors.textDark,
          fontSize: 15,
          fontWeight: FontWeight.w800,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: GirviStyles.fieldHint.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          errorStyle: const TextStyle(height: 0, fontSize: 0),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
          filled: true,
          fillColor: GirviColors.inputBg,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide:
                const BorderSide(color: GirviColors.cardBorder, width: 1.2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide:
                const BorderSide(color: GirviColors.cardBorder, width: 1.2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(6),
            borderSide:
                const BorderSide(color: GirviColors.brandGold, width: 1.6),
          ),
        ),
      ),
    );
  }
}

class _LedgerDropdownCell<T> extends StatelessWidget {
  const _LedgerDropdownCell({
    required this.width,
    required this.value,
    required this.items,
    required this.onChanged,
    this.accent,
  });

  final double width;
  final T value;
  final List<DropdownMenuItem<T>> items;
  final void Function(T?) onChanged;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final color = accent ?? GirviColors.textDark;
    return SizedBox(
      width: width,
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: accent?.withValues(alpha: 0.10) ?? GirviColors.inputBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: accent?.withValues(alpha: 0.36) ?? GirviColors.cardBorder,
            width: 1.2,
          ),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<T>(
            value: value,
            items: items,
            onChanged: onChanged,
            isExpanded: true,
            dropdownColor: GirviColors.cardBg,
            borderRadius: BorderRadius.circular(10),
            icon: Icon(
              GirviIcons.expandDown,
              color: color,
              size: 16,
            ),
            style: GirviStyles.fieldInput.copyWith(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ),
    );
  }
}

class _LedgerPurityCell extends StatelessWidget {
  const _LedgerPurityCell({
    required this.width,
    required this.item,
  });

  final double width;
  final _PledgedItemDraft item;

  @override
  Widget build(BuildContext context) {
    final options = _purityOptionsForMetal(item.metalType);
    return SizedBox(
      width: width,
      height: 38,
      child: Container(
        decoration: BoxDecoration(
          color: GirviColors.inputBg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: GirviColors.cardBorder, width: 1.2),
        ),
        child: Row(
          children: [
            Expanded(
              child: Center(
                child: SizedBox(
                  height: 22,
                  child: TextFormField(
                    controller: item.customPurityCtrl,
                    focusNode: item.customPurityFocus,
                    maxLines: 1,
                    textAlign: TextAlign.center,
                    textAlignVertical: TextAlignVertical.center,
                    style: GirviStyles.fieldInput.copyWith(
                      color: GirviColors.brandDeep,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      height: 1.0,
                    ),
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: 'Custom',
                      hintStyle: GirviStyles.fieldHint.copyWith(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        height: 1.0,
                      ),
                      errorStyle: const TextStyle(height: 0, fontSize: 0),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    validator: (value) {
                      if (item.purity == MetalPurity.other &&
                          (value == null || value.trim().isEmpty)) {
                        return 'Required';
                      }
                      return null;
                    },
                    onChanged: item.setPurityText,
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 34,
              height: 38,
              child: PopupMenuButton<MetalPurity>(
                tooltip: 'Select purity',
                icon: const Icon(
                  GirviIcons.expandDown,
                  color: GirviColors.textMuted,
                  size: 18,
                ),
                color: GirviColors.cardBg,
                position: PopupMenuPosition.under,
                padding: EdgeInsets.zero,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: const BorderSide(color: GirviColors.cardBorder),
                ),
                onSelected: (purity) {
                  item.setPurity(purity);
                  if (purity == MetalPurity.other) {
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      item.customPurityFocus.requestFocus();
                    });
                  }
                },
                itemBuilder: (context) => options.map(
                  (purity) {
                    final label = purity == MetalPurity.other
                        ? 'Custom'
                        : purity.shortLabel;
                    return PopupMenuItem<MetalPurity>(
                      value: purity,
                      height: 36,
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          color: purity == MetalPurity.other
                              ? GirviColors.textBody
                              : GirviColors.brandDeep,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    );
                  },
                ).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LedgerReadOnlyCell extends StatelessWidget {
  const _LedgerReadOnlyCell({
    required this.width,
    required this.value,
    required this.color,
  });

  final double width;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Container(
        height: 38,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withValues(alpha: 0.18)),
        ),
        child: Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.manrope(
            color: color,
            fontSize: 15,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}
