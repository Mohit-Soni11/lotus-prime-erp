import 'package:flutter/material.dart';
import '../../theme/lotus_tokens.dart';

class BankAccountSelectionOption {
  const BankAccountSelectionOption({required this.id, required this.label});

  final int id;
  final String label;
}

/// The compact bank selector used by payment and settlement screens.
class BankAccountSelectionField extends StatelessWidget {
  const BankAccountSelectionField({
    super.key,
    required this.label,
    required this.options,
    required this.selectedId,
    required this.onSelected,
    this.dropdownKey,
    this.hint = 'Choose bank account',
    this.errorText,
  });

  static const surfaceColor = Color(0xFFFFFFFF);
  static const borderColor = Color(0xFFE5E0D8);
  static const textColor = LotusColors.documentInk;
  static const hintColor = Color(0xFF475569);

  final String label;
  final String hint;
  final List<BankAccountSelectionOption> options;
  final int? selectedId;
  final ValueChanged<int?>? onSelected;
  final Key? dropdownKey;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    final value =
        options.any((option) => option.id == selectedId) ? selectedId : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: textColor,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 6),
        InputDecorator(
          decoration: InputDecoration(
            isDense: true,
            filled: true,
            fillColor: surfaceColor,
            errorText: errorText,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: const BorderSide(color: borderColor),
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(9),
              borderSide: const BorderSide(color: borderColor),
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              key: dropdownKey,
              value: value,
              isExpanded: true,
              dropdownColor: surfaceColor,
              iconEnabledColor: textColor,
              style: const TextStyle(
                color: textColor,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
              hint: Text(
                hint,
                style: const TextStyle(color: hintColor, fontSize: 12.5),
              ),
              items: [
                for (final option in options)
                  DropdownMenuItem<int>(
                    value: option.id,
                    child: Text(
                      option.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: onSelected,
            ),
          ),
        ),
      ],
    );
  }
}
