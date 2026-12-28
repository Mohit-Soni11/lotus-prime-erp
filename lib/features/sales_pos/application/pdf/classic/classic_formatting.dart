part of '../pos_lotus_classic_invoice_pdf_layout.dart';

extension _ClassicFormatting on PosLotusClassicInvoicePdfLayout {
  pw.Widget _emptyPanel(String message) {
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PosLotusClassicInvoicePdfLayout._surface,
        border: pw.Border.all(color: PosLotusClassicInvoicePdfLayout._line),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(7)),
      ),
      child: pw.Text(
        message,
        style: const pw.TextStyle(
            color: PosLotusClassicInvoicePdfLayout._ink, fontSize: 9),
      ),
    );
  }

  String _billTypeLabel(PosInvoiceModel invoice) =>
      invoice.billType == BillType.gst ? 'TAX INVOICE' : 'SALES INVOICE';

  String _changeSettlementLabel(RefundMethod? method) {
    switch (method) {
      case RefundMethod.cash:
        return 'Returned to customer in Cash';
      case RefundMethod.upi:
        return 'Returned to customer through UPI';
      case RefundMethod.refundPayable:
        return 'Added to Customer Refund Payable';
      case null:
        return '';
    }
  }

  String _paymentModeLabel(PaymentMode? mode) {
    switch (mode) {
      case PaymentMode.cash:
        return 'Cash';
      case PaymentMode.upi:
        return PosPaymentLabels.upi;
      case PaymentMode.card:
        return 'Card';
      case PaymentMode.advance:
        return 'Customer Advance';
      case null:
        return '';
    }
  }

  BillSettings _getMetalConfig(MetalType metal) {
    return metalPrintSettings[metal] ?? BillSettings();
  }

  List<TradeInItemModel> _visibleTradeInItems(PosInvoiceModel invoice) {
    return invoice.tradeInItems
        .where((item) => _getMetalConfig(item.metal).showExchangeBreakdown)
        .toList(growable: false);
  }

  bool _hasPrintableCopy(String value) {
    final text = value.trim();
    return text.isNotEmpty && text != '0' && text != '-';
  }

  String _fallback(String value, String fallback) {
    final text = value.trim();
    return text.isEmpty ? fallback : text;
  }

  String _weightText(String value) {
    final clean = value.trim();
    if (clean.isEmpty) {
      return '0 g';
    }
    final parsed = double.tryParse(clean.replaceAll(RegExp(r'[^0-9.]'), ''));
    if (parsed == null) {
      return '$clean g';
    }
    return '${PosInvoicePdfValueFormatter.grams(parsed)} g';
  }

  String _amount(double value) => PosInvoicePdfValueFormatter.rupees(value);

  bool _isScopedSectionExcess(PosInvoiceModel invoice) =>
      invoice.isMetalScopedCopy && invoice.netPayable < -posInvoiceMoneyEpsilon;

  String _paymentStatusLabel(PosInvoiceModel invoice) =>
      _isScopedSectionExcess(invoice)
          ? 'ADJUSTED'
          : PosInvoiceFinancialBreakdown.status(invoice).label;

  String _initials(String value) {
    final words = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .toList();
    if (words.isEmpty) return 'LS';
    final initials = words.take(2).map((word) => word[0].toUpperCase()).join();
    return initials.isEmpty ? 'LS' : initials;
  }

  pw.MemoryImage? _loadLogoImage(String rawPath) {
    final bytes = _readLogoBytes(rawPath);
    if (bytes == null || bytes.isEmpty) return null;
    try {
      return pw.MemoryImage(bytes);
    } catch (_) {
      // Old or damaged logo files should not prevent the invoice from printing.
      return null;
    }
  }

  Uint8List? _readLogoBytes(String rawPath) {
    var path = rawPath.trim();
    if (path.isEmpty) return null;

    try {
      final uri = Uri.tryParse(path);
      if (uri != null && uri.isScheme('file')) {
        path = uri.toFilePath();
      }

      final candidates = <File>[
        File(path),
        if (!_isAbsolutePath(path))
          File('${Directory.current.path}${Platform.pathSeparator}$path'),
      ];

      for (final file in candidates) {
        if (file.existsSync()) {
          return file.readAsBytesSync();
        }
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  bool _isAbsolutePath(String path) {
    if (path.startsWith('/') || path.startsWith(r'\')) return true;
    return RegExp(r'^[A-Za-z]:[\\/]').hasMatch(path);
  }
}
