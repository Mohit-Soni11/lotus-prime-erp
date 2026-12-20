part of 'purchase_billing_policy_form.dart';

class _PrintVisibilityGrid extends StatelessWidget {
  final PurchaseBillingModel model;
  final Color accent;
  final ValueChanged<bool> onPrintTermsChanged;
  final ValueChanged<bool> onPrintSellerDeclarationChanged;
  final ValueChanged<bool> onPrintReturnPolicyChanged;
  final ValueChanged<bool> onPrintBuybackPolicyChanged;
  final ValueChanged<bool> onPrintFooterChanged;

  const _PrintVisibilityGrid({
    required this.model,
    required this.accent,
    required this.onPrintTermsChanged,
    required this.onPrintSellerDeclarationChanged,
    required this.onPrintReturnPolicyChanged,
    required this.onPrintBuybackPolicyChanged,
    required this.onPrintFooterChanged,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      PurchaseBillingToggleTile(
        label: 'Print Seller Declaration',
        description: 'Include ownership and responsibility declaration on PDF.',
        value: model.printSellerDeclaration,
        accent: accent,
        onChanged: onPrintSellerDeclarationChanged,
      ),
      PurchaseBillingToggleTile(
        label: 'Print Terms & Conditions',
        description: 'Include Terms & Conditions on purchase PDF.',
        value: model.printTermsAndConditions,
        accent: accent,
        onChanged: onPrintTermsChanged,
      ),
      PurchaseBillingToggleTile(
        label: 'Print Payout Policy',
        description: 'Include valuation and payout policy copy.',
        value: model.printBuybackPolicy,
        accent: accent,
        onChanged: onPrintBuybackPolicyChanged,
      ),
      PurchaseBillingToggleTile(
        label: 'Print Reclaim Policy',
        description: 'Include seller reclaim and penalty policy copy.',
        value: model.printReturnPolicy,
        accent: accent,
        onChanged: onPrintReturnPolicyChanged,
      ),
      PurchaseBillingToggleTile(
        label: 'Print Footer',
        description: 'Include footer message and acknowledgement on PDF.',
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
        final columns = constraints.maxWidth >= 1120
            ? 4
            : constraints.maxWidth >= 820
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
  final String? prefix;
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
    this.prefix,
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
            prefixText: prefix,
            prefixStyle: GoogleFonts.inter(
              color: BillingSetupColors.textDark,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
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
                color: BillingSetupColors.purchaseBrand,
                width: 1.6,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DecimalInputFormatter extends TextInputFormatter {
  final int maxIntegerDigits;

  const _DecimalInputFormatter({
    required this.maxIntegerDigits,
  });

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text;
    if (text.isEmpty) return newValue;
    final pattern = RegExp(
      '^\\d{0,$maxIntegerDigits}(\\.\\d{0,2})?\$',
    );
    if (pattern.hasMatch(text)) {
      return newValue;
    }
    return oldValue;
  }
}
