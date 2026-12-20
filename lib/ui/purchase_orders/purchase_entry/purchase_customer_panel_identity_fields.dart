part of 'purchase_customer_panel.dart';

extension _PurchaseCustomerPanelIdentityFields on _PurchaseCustomerPanelState {
  Widget _buildInput({
    required String label,
    required String hint,
    required TextEditingController controller,
    bool isNumber = false,
    bool isCaps = false,
    int? maxLength,
    int maxLines = 1,
    double height = 46,
    double? inputFontSize,
    List<TextInputFormatter>? inputFormatters,
    TextCapitalization textCapitalization = TextCapitalization.none,
    IconData? icon,
  }) {
    final isMultiline = maxLines > 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 5,
              height: 5,
              decoration: const BoxDecoration(
                color: PurchaseEntryColors.purchaseAccent,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: PurchaseEntryColors.textDark,
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: height,
          child: TextField(
            controller: controller,
            keyboardType: isMultiline
                ? TextInputType.multiline
                : (isNumber ? TextInputType.number : TextInputType.text),
            textCapitalization:
                isCaps ? TextCapitalization.characters : textCapitalization,
            inputFormatters: inputFormatters,
            maxLength: maxLength,
            maxLines: maxLines,
            textAlignVertical:
                isMultiline ? TextAlignVertical.top : TextAlignVertical.center,
            style: PurchaseEntryStyles.inputText.copyWith(
              fontSize: inputFontSize,
              height: isMultiline ? 1.22 : 1.0,
            ),
            decoration: InputDecoration(
              counterText: '',
              hintText: hint,
              hintStyle: TextStyle(
                color: PurchaseEntryColors.textMuted.withValues(alpha: 0.6),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
              prefixIcon: icon != null
                  ? Padding(
                      padding: EdgeInsets.only(
                        top: isMultiline ? 10 : 0,
                        left: 10,
                        right: 8,
                      ),
                      child: Icon(
                        icon,
                        size: 18,
                        color: PurchaseEntryColors.textMuted,
                      ),
                    )
                  : null,
              prefixIconConstraints: const BoxConstraints(
                minWidth: 38,
                minHeight: 36,
              ),
              filled: true,
              fillColor: PurchaseEntryColors.formInputBg,
              contentPadding: EdgeInsets.fromLTRB(
                icon == null ? 10 : 0,
                isMultiline ? 9 : 0,
                10,
                isMultiline ? 8 : 0,
              ),
              border: OutlineInputBorder(
                borderSide:
                    const BorderSide(color: PurchaseEntryColors.bodyBorder),
                borderRadius: BorderRadius.circular(10),
              ),
              enabledBorder: OutlineInputBorder(
                borderSide:
                    const BorderSide(color: PurchaseEntryColors.bodyBorder),
                borderRadius: BorderRadius.circular(10),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: const BorderSide(
                  color: PurchaseEntryColors.purchaseAccent,
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
