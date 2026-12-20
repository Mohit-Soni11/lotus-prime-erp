part of '../banking_tab.dart';

extension _AccountFields on _BankAccountCardState {
  Widget _buildThemeInput({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController ctrl,
    FocusNode? focusNode,
    FocusNode? nextFocus,
    TextInputType inputType = TextInputType.text,
    bool isCapital = false,
    bool isObscure = false,
    Color? brandColor,
    List<TextInputFormatter>? inputFormatters,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: BankingStyles.fieldLabel),
        const SizedBox(height: 8),
        AnimatedBuilder(
          animation: focusNode ?? ChangeNotifier(),
          builder: (context, child) {
            bool isActive = !_isLocked && (focusNode?.hasFocus ?? false);
            Color iconColor = isActive
                ? BankingColors.goldAccent
                : (ctrl.text.isNotEmpty
                    ? (brandColor ?? BankingColors.iconSuccess)
                    : BankingColors.textHint);

            return Container(
              constraints:
                  const BoxConstraints(minHeight: BankingStyles.hInputField),
              decoration: isActive
                  ? BankingStyles.activeInputDecoration
                  : BankingStyles.inputDecoration(_isLocked),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(width: 14),
                  AnimatedSwitcher(
                      duration: const Duration(milliseconds: 300),
                      child: Icon(icon,
                          key: ValueKey(iconColor),
                          size: 20,
                          color: iconColor)),
                  const SizedBox(width: 10),
                  Container(
                      width: 1, height: 24, color: BankingColors.borderLight),
                  const SizedBox(width: 10),
                  Expanded(
                    child: child!,
                  )
                ],
              ),
            );
          },
          child: TextFormField(
            controller: ctrl,
            readOnly: _isLocked,
            focusNode: focusNode,
            obscureText: isObscure,
            keyboardType: inputType,
            textCapitalization: isCapital
                ? TextCapitalization.characters
                : TextCapitalization.none,
            inputFormatters: inputFormatters,
            validator: validator,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            onFieldSubmitted: (_) => nextFocus != null
                ? FocusScope.of(context).requestFocus(nextFocus)
                : null,
            style: BankingStyles.fieldText,
            decoration: InputDecoration(
              border: InputBorder.none,
              hintText: hint,
              hintStyle: BankingStyles.fieldHint,
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
              errorStyle: const TextStyle(
                  color: BankingColors.btnDanger, fontSize: 11, height: 1.2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdownInput(
      {required String label,
      required IconData icon,
      required String value,
      required List<String> items,
      required Function(String?) onChanged,
      Color? brandColor}) {
    Color iconColor = !_isLocked
        ? BankingColors.goldAccent
        : (brandColor ?? BankingColors.iconSuccess);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: BankingStyles.fieldLabel),
        const SizedBox(height: 8),
        Container(
          height: BankingStyles.hInputField,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BankingStyles.inputDecoration(_isLocked),
          child: Row(
            children: [
              Icon(icon, size: 20, color: iconColor),
              const SizedBox(width: 10),
              Container(width: 1, height: 24, color: BankingColors.borderLight),
              const SizedBox(width: 10),
              Expanded(
                child: _isLocked
                    ? Container(
                        alignment: Alignment.centerLeft,
                        child: Text(value, style: BankingStyles.fieldText))
                    : DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          dropdownColor: BankingColors.cardBg,
                          borderRadius: BorderRadius.circular(12),
                          value: items.contains(value) ? value : items[0],
                          isExpanded: true,
                          icon: const Icon(BankingIcons.arrowRight,
                              color: BankingColors.textBody),
                          style: BankingStyles.fieldText,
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
