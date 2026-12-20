part of 'silver_supplier_panel.dart';

extension _SilverSupplierPanelInputs on _AddSilverStockSupplierPanelState {
  Widget _buildInput({
    required String label,
    required String hint,
    required TextEditingController controller,
    bool isNumber = false,
    bool readOnly = false,
    List<TextInputFormatter>? inputFormatters,
    IconData? icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 5,
              height: 5,
              decoration: const BoxDecoration(
                color: SilverStockColors.brandSilver,
                shape: BoxShape.circle,
              ),
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: SilverStockStyles.fieldLabel.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: SilverStockColors.textDark,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 46,
          child: TextField(
            controller: controller,
            readOnly: readOnly,
            keyboardType: isNumber ? TextInputType.number : TextInputType.text,
            inputFormatters: inputFormatters,
            style: SilverStockStyles.fieldInput.copyWith(fontSize: 14),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: SilverStockStyles.fieldHint.copyWith(
                color: SilverStockColors.textHint.withValues(alpha: 0.7),
                fontSize: 13,
              ),
              prefixIcon: icon != null
                  ? Icon(icon, size: 18, color: SilverStockColors.textMuted)
                  : null,
              filled: true,
              fillColor: readOnly
                  ? SilverStockColors.inputBgLocked
                  : SilverStockColors.inputBg,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 0,
              ),
              border: OutlineInputBorder(
                borderSide: const BorderSide(
                  color: SilverStockColors.cardBorder,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              enabledBorder: OutlineInputBorder(
                borderSide: const BorderSide(
                  color: SilverStockColors.cardBorder,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: const BorderSide(
                  color: SilverStockColors.brandSilver,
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
