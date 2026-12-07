class JewelleryInvoicePolicyClause {
  final String number;
  final String englishTitle;
  final String englishBody;
  final String hindiTitle;
  final String hindiBody;

  const JewelleryInvoicePolicyClause({
    required this.number,
    required this.englishTitle,
    required this.englishBody,
    required this.hindiTitle,
    required this.hindiBody,
  });
}

class JewelleryInvoicePolicyDeduction {
  final String englishText;
  final String hindiText;

  const JewelleryInvoicePolicyDeduction({
    required this.englishText,
    required this.hindiText,
  });
}

class JewelleryInvoicePolicyCopy {
  final String text;
  final String englishSectionTitle;
  final String hindiSectionTitle;
  final double bodyFontSize;
  final List<JewelleryInvoicePolicyClause> clauses;
  final List<JewelleryInvoicePolicyDeduction> deductions;

  const JewelleryInvoicePolicyCopy({
    required this.text,
    required this.englishSectionTitle,
    required this.hindiSectionTitle,
    required this.bodyFontSize,
    required this.clauses,
    required this.deductions,
  });
}
