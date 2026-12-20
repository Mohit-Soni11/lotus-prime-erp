part of '../pos_invoice_pdf_builder.dart';

extension _PurityFormat on _PosInvoicePdfDocumentBuilder {
  String _hsnCode(SaleItemModel item) {
    final code = item.invoiceHsnCode?.trim() ?? '';
    return code.isEmpty ? '-' : code;
  }

  String _formatMakingCharge(
    SaleItemModel item,
    BillSettings config, {
    required bool isWholesale,
  }) {
    return PosInvoicePdfValueFormatter.making(
      item,
      config,
      isWholesale: isWholesale,
    );
  }

  String _formatCompactNumber(double value) {
    final rounded = value.roundToDouble();
    if ((value - rounded).abs() < 0.0001) {
      return rounded.toStringAsFixed(0);
    }
    return value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  String _formatWeightText(
    String value, {
    double fallback = 0.0,
    bool includeUnit = true,
  }) {
    final clean = value.trim();
    final parsed = clean.isEmpty
        ? fallback
        : double.tryParse(clean.replaceAll(RegExp(r'[^0-9.]'), '')) ?? fallback;
    final formatted = PosInvoicePdfValueFormatter.grams(parsed);
    return includeUnit ? '$formatted g' : formatted;
  }

  String _formatPurity(SaleItemModel item) {
    final text = item.purityCtrl.text.trim();
    final tunch = item.tunch;

    switch (item.metal) {
      case MetalType.gold:
        final match = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(text);
        final ktVal = match != null
            ? double.tryParse(match.group(1)!)
            : (tunch > 0 ? tunch : null);

        if (ktVal != null && ktVal > 0) {
          final pct = _ktToPercent(ktVal);
          return '${ktVal % 1 == 0 ? ktVal.toInt() : ktVal}KT ($pct%)';
        }
        return text.isNotEmpty ? text : '-';

      case MetalType.silver:
        if (tunch > 0) {
          final clean = tunch % 1 == 0
              ? tunch.toInt().toString()
              : tunch.toStringAsFixed(1);
          return '$clean%';
        }
        if (text.isNotEmpty) return '$text%';
        return '-';

      case MetalType.platinum:
        if (tunch > 0) return '${tunch.toStringAsFixed(1)}%';
        if (text.isNotEmpty) return text;
        return '-';

      case MetalType.diamond:
        if (text.isNotEmpty) return text;
        if (tunch > 0) return '${_formatCompactNumber(tunch)}ct';
        return '-';
    }
  }

  String _ktToPercent(double kt) {
    switch (kt.round()) {
      case 9:
        return '37.5';
      case 10:
        return '41.7';
      case 12:
        return '50.0';
      case 14:
        return '58.5';
      case 18:
        return '75.0';
      case 20:
        return '83.3';
      case 21:
        return '87.5';
      case 22:
        return '91.60';
      case 23:
        return '95.8';
      case 24:
        return '99.99';
      default:
        final pct = (kt / 24) * 100;
        return pct.toStringAsFixed(1);
    }
  }
}
