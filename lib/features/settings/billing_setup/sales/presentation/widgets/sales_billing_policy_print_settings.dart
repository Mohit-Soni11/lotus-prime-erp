part of 'sales_billing_policy_form.dart';

class _TermsAndPrintFields extends StatelessWidget {
  final SalesBillingModel model;
  final SalesBillingPolicyInput input;
  final Color accent;
  final TextEditingController termsController;
  final TextEditingController footerController;
  final ValueChanged<SalesBillingPolicyInput> onInputChanged;
  final ValueChanged<bool> onPrintTermsChanged;
  final ValueChanged<bool> onPrintReturnPolicyChanged;
  final ValueChanged<bool> onPrintBuybackPolicyChanged;
  final ValueChanged<bool> onPrintFooterChanged;

  const _TermsAndPrintFields({
    required this.model,
    required this.input,
    required this.accent,
    required this.termsController,
    required this.footerController,
    required this.onInputChanged,
    required this.onPrintTermsChanged,
    required this.onPrintReturnPolicyChanged,
    required this.onPrintBuybackPolicyChanged,
    required this.onPrintFooterChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _TextInput(
          label: 'Terms & Conditions',
          helper: 'English and Hindi print copy, one point per line',
          hintText:
              'Example:\nOriginal bill is mandatory for service claims.\nसेवा दावे के लिए मूल बिल आवश्यक है.\n\nItems damaged after purchase are not eligible for return.\nखरीद के बाद क्षतिग्रस्त वस्तु रिटर्न के लिए मान्य नहीं होगी.',
          controller: termsController,
          maxLines: 9,
          onChanged: (value) => onInputChanged(
            input.copyWith(termsAndConditions: value),
          ),
        ),
        const SizedBox(height: 14),
        _TextInput(
          label: 'Footer Message',
          helper: 'Complete English and Hindi footer printed at bill bottom',
          hintText:
              'Thank you for shopping with us! Visit us again.\nखरीदारी के लिए धन्यवाद! फिर पधारें.\nThis is a computer generated tax invoice.',
          controller: footerController,
          maxLines: 4,
          onChanged: (value) => onInputChanged(
            input.copyWith(footerMessage: value),
          ),
        ),
        const SizedBox(height: 14),
        _PrintVisibilityGrid(
          model: model,
          accent: accent,
          onPrintTermsChanged: onPrintTermsChanged,
          onPrintReturnPolicyChanged: onPrintReturnPolicyChanged,
          onPrintBuybackPolicyChanged: onPrintBuybackPolicyChanged,
          onPrintFooterChanged: onPrintFooterChanged,
        ),
      ],
    );
  }
}

class _PrintVisibilityGrid extends StatelessWidget {
  final SalesBillingModel model;
  final Color accent;
  final ValueChanged<bool> onPrintTermsChanged;
  final ValueChanged<bool> onPrintReturnPolicyChanged;
  final ValueChanged<bool> onPrintBuybackPolicyChanged;
  final ValueChanged<bool> onPrintFooterChanged;

  const _PrintVisibilityGrid({
    required this.model,
    required this.accent,
    required this.onPrintTermsChanged,
    required this.onPrintReturnPolicyChanged,
    required this.onPrintBuybackPolicyChanged,
    required this.onPrintFooterChanged,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      SalesBillingToggleTile(
        label: 'Print Terms & Conditions',
        description: 'Include Terms & Conditions on invoice PDF.',
        value: model.printTermsAndConditions,
        accent: accent,
        onChanged: onPrintTermsChanged,
      ),
      SalesBillingToggleTile(
        label: 'Print Return Policy',
        description: 'Include Return Policy copy on invoice PDF.',
        value: model.printReturnPolicy,
        accent: accent,
        onChanged: onPrintReturnPolicyChanged,
      ),
      SalesBillingToggleTile(
        label: 'Print Buyback Policy',
        description: 'Include Buyback Policy copy on invoice PDF.',
        value: model.printBuybackPolicy,
        accent: accent,
        onChanged: onPrintBuybackPolicyChanged,
      ),
      SalesBillingToggleTile(
        label: 'Print Footer',
        description: 'Include footer message on invoice PDF.',
        value: model.printFooterMessage,
        accent: accent,
        onChanged: onPrintFooterChanged,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 660 ? 2 : 1;
        const gap = 12.0;
        final itemWidth =
            (constraints.maxWidth - (gap * (columns - 1))) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: items
              .map((item) => SizedBox(width: itemWidth, child: item))
              .toList(growable: false),
        );
      },
    );
  }
}

class _PolicyControlGrid extends StatelessWidget {
  final List<Widget> children;

  const _PolicyControlGrid({required this.children});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1180
            ? 5
            : constraints.maxWidth >= 900
                ? 3
                : constraints.maxWidth >= 620
                    ? 2
                    : 1;
        const gap = 12.0;
        final itemWidth =
            (constraints.maxWidth - (gap * (columns - 1))) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: children
              .map(
                (child) => SizedBox(
                  width: itemWidth,
                  child: _PolicyControlCard(child: child),
                ),
              )
              .toList(growable: false),
        );
      },
    );
  }
}

class _PolicyControlCard extends StatelessWidget {
  final Widget child;

  const _PolicyControlCard({required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFAFBFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFDCE3EA)),
      ),
      child: child,
    );
  }
}

class _ResponsivePair extends StatelessWidget {
  final Widget first;
  final Widget second;

  const _ResponsivePair({
    required this.first,
    required this.second,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 660) {
          return Column(
            children: [
              first,
              const SizedBox(height: 14),
              second,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: 14),
            Expanded(child: second),
          ],
        );
      },
    );
  }
}

class _TextInput extends StatelessWidget {
  final String label;
  final String? helper;
  final String? hintText;
  final String? suffix;
  final TextEditingController controller;
  final TextInputType keyboardType;
  final List<TextInputFormatter>? inputFormatters;
  final int maxLines;
  final ValueChanged<String> onChanged;

  const _TextInput({
    required this.label,
    required this.controller,
    required this.onChanged,
    this.helper,
    this.hintText,
    this.suffix,
    this.keyboardType = TextInputType.text,
    this.inputFormatters,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            color: BillingSetupColors.textBody,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (helper != null) ...[
          const SizedBox(height: 3),
          Text(
            helper!,
            style: GoogleFonts.inter(
              color: const Color(0xFF475569),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: maxLines > 1 ? TextInputType.multiline : keyboardType,
          textInputAction:
              maxLines > 1 ? TextInputAction.newline : TextInputAction.next,
          inputFormatters: inputFormatters,
          maxLines: maxLines,
          onChanged: onChanged,
          style: GoogleFonts.inter(
            color: BillingSetupColors.textDark,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          decoration: InputDecoration(
            hintText: hintText,
            suffixText: suffix,
            suffixStyle: GoogleFonts.inter(
              color: BillingSetupColors.textDark,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
            hintStyle: GoogleFonts.inter(
              color: const Color(0xFF64748B),
              fontSize: 13,
              height: 1.35,
              fontWeight: FontWeight.w500,
            ),
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFCBD5E1),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFCBD5E1),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                  color: BillingSetupColors.salesBrand, width: 1.6),
            ),
          ),
        ),
      ],
    );
  }
}

class _SelectInput extends StatelessWidget {
  final String label;
  final String? helper;
  final String value;
  final List<String> items;
  final String Function(String value)? itemLabel;
  final Color accent;
  final ValueChanged<String> onChanged;

  const _SelectInput({
    required this.label,
    required this.value,
    required this.items,
    required this.accent,
    required this.onChanged,
    this.helper,
    this.itemLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            color: BillingSetupColors.textBody,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (helper != null) ...[
          const SizedBox(height: 3),
          Text(
            helper!,
            style: GoogleFonts.inter(
              color: const Color(0xFF475569),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: items.contains(value) ? value : items.first,
          isExpanded: true,
          dropdownColor: Colors.white,
          menuMaxHeight: 320,
          icon: Icon(Icons.keyboard_arrow_down_rounded, color: accent),
          style: GoogleFonts.inter(
            color: BillingSetupColors.textDark,
            fontSize: 14.5,
            fontWeight: FontWeight.w800,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFCBD5E1),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(
                color: Color(0xFFCBD5E1),
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: accent, width: 1.4),
            ),
          ),
          items: items
              .map(
                (item) => DropdownMenuItem<String>(
                  value: item,
                  child: Text(
                    itemLabel?.call(item) ?? item,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: BillingSetupColors.textDark,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              )
              .toList(growable: false),
          selectedItemBuilder: (context) {
            return items
                .map(
                  (item) => Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      itemLabel?.call(item) ?? item,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        color: BillingSetupColors.textDark,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                )
                .toList(growable: false);
          },
          onChanged: (value) {
            if (value != null) onChanged(value);
          },
        ),
      ],
    );
  }
}

class _DecimalInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;
    if (RegExp(r'^\d{0,3}(\.\d{0,2})?$').hasMatch(text)) {
      return newValue;
    }
    return oldValue;
  }
}
