part of 'notice_statement_data.dart';

extension _NoticeStatementDataFactChecks on NoticeStatementData {
  bool _isDisplayedFact(String line) {
    if (line == (isHindi ? 'साधारण ब्याज अवधि' : 'Simple Interest Period') ||
        line.startsWith(isHindi ? 'चक्रवृद्धि अवधि ' : 'Compound Period ') ||
        line.startsWith(
            isHindi ? 'शेष चक्रवृद्धि अवधि' : 'Remaining Compound Period')) {
      return true;
    }
    final divider = line.indexOf(':');
    if (divider < 1) return false;
    final key = line.substring(0, divider).trim();
    final displayedKeys = isHindi
        ? <String>{
            'गिरवी वस्तु',
            'वस्तु का नाम',
            'शुद्धता',
            'नेट वजन',
            'मूल मूलधन',
            'मूलधन राशि',
            'गिरवी तारीख',
            'परिपक्वता तारीख',
            'वास्तविक अवधि',
            'सहमति की ऋण अवधि',
            'बीती हुई ऋण अवधि',
            'गिरवी रखने की अवधि',
            'गिरवी रखे हुए समय',
            'ब्याज की गणना अवधि',
            'मूल ऋण अवधि',
            'वर्तमान ऋण अवधि',
            'ब्याज योग्य महीने',
            'कुल कैलेंडर अवधि',
            'चार्जेबल ब्याज अवधि',
            'अवधि',
            'ओपनिंग राशि',
            'मासिक ब्याज दर',
            'एक माह का ब्याज',
            'चार्जेबल माह',
            'इस अवधि का ब्याज',
            'क्लोजिंग राशि',
            'क्लोजिंग / बकाया राशि',
            'मूलधन बकाया',
            'ब्याज बकाया',
            'मूलधन समायोजन',
            'ब्याज समायोजन',
            'अंतिम कुल देय राशि',
            'अंतिम बकाया राशि',
            'ब्याज अवधि शुरू',
            'ब्याज अवधि समाप्त',
            'चक्रवृद्धि चक्र',
            'कुल ब्याज',
            'कुल खाता राशि',
            'कुल राशि',
            'प्राप्त मूलधन कुल',
            'प्राप्त ब्याज कुल',
            'ब्याज समायोजन कुल',
            'कुल प्राप्त राशि',
            'प्राप्त भुगतान',
            'कुल समायोजन',
            'दर्ज समायोजन',
            'स्वीकृत छूट',
          }
        : <String>{
            'Pledged Item',
            'Item Name',
            'Purity',
            'Net Weight',
            'Original Principal',
            'Principal Amount',
            'Pledge Date',
            'Maturity Date',
            'Actual Duration',
            'Agreed Loan Term',
            'Elapsed Loan Period',
            'Pledged For',
            'Time Since Pledge',
            'Interest Charged For',
            'Original Loan Period',
            'Current Loan Period',
            'Total Calendar Duration',
            'Chargeable Interest Period',
            'Period',
            'Opening Amount',
            'Monthly Interest Rate',
            'Interest per Month',
            'Chargeable Months',
            'Interest for Period',
            'Closing Amount',
            'Closing / Outstanding Amount',
            'Principal Outstanding',
            'Interest Outstanding',
            'Principal Adjustment',
            'Interest Adjustment',
            'Final Total Payable',
            'Final Outstanding',
            'Interest Period From',
            'Interest Period To',
            'Compounding Cycle',
            'Gross Interest',
            'Total Interest',
            'Total Account Charges',
            'Total Amount',
            'Principal Paid Total',
            'Interest Paid Total',
            'Interest Adjustment Total',
            'Total Received',
            'Payments Received',
            'Total Adjustments',
            'Recorded Adjustment',
            'Approved Discount',
          };
    return displayedKeys.contains(key);
  }

  String? _sumAmounts(String? first, String? second,
      {bool requireBoth = false}) {
    if (first == null && second == null) return null;
    if (requireBoth && (first == null || second == null)) return null;
    if (first == null) return second;
    if (second == null) return first;
    final left = double.tryParse(first.replaceAll(RegExp(r'[^0-9.-]'), ''));
    final right = double.tryParse(second.replaceAll(RegExp(r'[^0-9.-]'), ''));
    if (left == null || right == null) return null;
    final prefix = first.trimLeft().startsWith('₹') ? '₹' : 'Rs';
    return '$prefix ${NumberFormat('#,##,##0.##', 'en_IN').format(left + right)}';
  }

  bool _hasPositiveAmount(String? formatted) {
    if (formatted == null) return false;
    final amount =
        double.tryParse(formatted.replaceAll(RegExp(r'[^0-9.-]'), ''));
    return amount != null && amount > 0;
  }
}
