part of '../tax_gst_tab.dart';

extension _FormControls on TaxGstTabState {
  Widget _buildThemeInput({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController ctrl,
    required bool isLocked,
    FocusNode? focusNode,
    FocusNode? nextFocus,
    int? maxLength,
    bool isCapital = false,
    Color? brandColor,
  }) {
    bool isActive = !isLocked && (focusNode?.hasFocus ?? false);
    Color iconColor = isActive
        ? TaxGstColors.goldAccent
        : (ctrl.text.isNotEmpty
            ? (brandColor ?? TaxGstColors.iconSuccess)
            : TaxGstColors.textHint);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TaxGstStyles.fieldLabel),
        const SizedBox(height: 8),
        Container(
          height: TaxGstStyles.hInputField,
          decoration: isActive
              ? TaxGstStyles.activeInputDecoration
              : TaxGstStyles.inputDecoration(isLocked),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: [
              AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Icon(icon,
                      key: ValueKey(iconColor), size: 20, color: iconColor)),
              const SizedBox(width: 12),
              Container(width: 1, height: 24, color: TaxGstColors.borderLight),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: ctrl,
                  readOnly: isLocked,
                  focusNode: focusNode,
                  textCapitalization: isCapital
                      ? TextCapitalization.characters
                      : TextCapitalization.none,
                  maxLength: maxLength,
                  inputFormatters: maxLength != null
                      ? [LengthLimitingTextInputFormatter(maxLength)]
                      : [],
                  onFieldSubmitted: (_) => nextFocus != null
                      ? FocusScope.of(context).requestFocus(nextFocus)
                      : null,
                  style: TaxGstStyles.fieldText,
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    counterText: "",
                    hintText: hint,
                    hintStyle: TaxGstStyles.fieldHint,
                    contentPadding: const EdgeInsets.only(bottom: 2),
                  ),
                ),
              )
            ],
          ),
        )
      ],
    );
  }

  Widget _buildDateInput(
      {required String label,
      required String hint,
      required IconData icon,
      required TextEditingController ctrl,
      required bool isLocked,
      required FocusNode focusNode}) {
    bool isActive = !isLocked && focusNode.hasFocus;
    Color iconColor = isActive
        ? TaxGstColors.goldAccent
        : (ctrl.text.isNotEmpty
            ? TaxGstColors.iconSuccess
            : TaxGstColors.textHint);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TaxGstStyles.fieldLabel),
        const SizedBox(height: 8),
        InkWell(
          onTap: isLocked ? null : () => _selectDate(ctrl),
          child: Container(
            height: TaxGstStyles.hInputField,
            decoration: isActive
                ? TaxGstStyles.activeInputDecoration
                : TaxGstStyles.inputDecoration(isLocked),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: Icon(icon,
                        key: ValueKey(iconColor), size: 20, color: iconColor)),
                const SizedBox(width: 12),
                Container(
                    width: 1, height: 24, color: TaxGstColors.borderLight),
                const SizedBox(width: 12),
                Expanded(
                  child: IgnorePointer(
                    child: TextFormField(
                      controller: ctrl,
                      readOnly: true,
                      focusNode: focusNode,
                      style: TaxGstStyles.fieldText,
                      decoration: InputDecoration(
                        border: InputBorder.none,
                        hintText: hint,
                        hintStyle: TaxGstStyles.fieldHint,
                        contentPadding: const EdgeInsets.only(bottom: 2),
                      ),
                    ),
                  ),
                )
              ],
            ),
          ),
        )
      ],
    );
  }

  Widget _buildDropdownInput(
      {required String label,
      required IconData icon,
      required String value,
      required List<String> items,
      required bool isLocked,
      required Function(String?) onChanged}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TaxGstStyles.fieldLabel),
        const SizedBox(height: 8),
        Container(
          height: TaxGstStyles.hInputField,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: TaxGstStyles.inputDecoration(isLocked),
          child: Row(
            children: [
              Icon(icon,
                  size: 20,
                  color: isLocked
                      ? TaxGstColors.textHint
                      : TaxGstColors.iconSuccess),
              const SizedBox(width: 12),
              Container(width: 1, height: 24, color: TaxGstColors.borderLight),
              const SizedBox(width: 12),
              Expanded(
                child: isLocked
                    ? Container(
                        alignment: Alignment.centerLeft,
                        child: Text(value, style: TaxGstStyles.fieldText),
                      )
                    : DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          dropdownColor: TaxGstColors.cardBg,
                          borderRadius: BorderRadius.circular(12),
                          value: items.contains(value) ? value : items[0],
                          isExpanded: true,
                          icon: const Icon(TaxGstIcons.arrowRight,
                              color: TaxGstColors.textBody),
                          style: TaxGstStyles.fieldText,
                          onChanged: onChanged,
                          items: items
                              .map((e) =>
                                  DropdownMenuItem(value: e, child: Text(e)))
                              .toList(),
                        ),
                      ),
              )
            ],
          ),
        )
      ],
    );
  }
}
