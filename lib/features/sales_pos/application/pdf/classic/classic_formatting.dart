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

  String _invoiceTitle(PosInvoiceModel invoice) {
    final metals = scopeService.collectMetals(invoice);
    if (metals.length == 1) {
      return '${metals.first.displayName.toUpperCase()} INVOICE';
    }
    return 'SALES INVOICE';
  }

  String _billTypeLabel(PosInvoiceModel invoice) {
    if (invoice.billType != BillType.gst) return 'Sales Invoice';
    return invoice.gstPricingMode == GstPricingMode.inclusive
        ? 'Legacy GST Included Tax Invoice'
        : 'Tax Invoice';
  }

  String _itemDescription(SaleItemModel item, BillSettings config) {
    final parts = <String>[
      _fallback(item.descCtrl.text, '${item.metal.displayName} Item'),
    ];
    if (config.showHuid && item.huidText.trim().isNotEmpty) {
      parts.add('HUID: ${item.huidText.trim()}');
    }
    if (PosInvoiceQuantityText.showInDescription(item, config.showPcs)) {
      parts.add(PosInvoiceQuantityText.format(item));
    }
    return parts.join('\n');
  }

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
          return '${_compact(ktVal)}KT';
        }
        return text.isNotEmpty ? text : '-';
      case MetalType.silver:
        if (text.isNotEmpty) return text;
        return tunch > 0 ? '${_compact(tunch)}%' : '-';
      case MetalType.platinum:
        if (text.isNotEmpty) return text;
        return tunch > 0 ? '${_compact(tunch)}%' : '-';
      case MetalType.diamond:
        if (text.isNotEmpty) return text;
        return tunch > 0 ? '${_compact(tunch)} ct' : '-';
    }
  }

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

  PdfColor _statusColor(PosInvoiceModel invoice) {
    final status = PosInvoiceFinancialBreakdown.status(invoice);
    return status.isDue
        ? PosLotusClassicInvoicePdfLayout._danger
        : PosLotusClassicInvoicePdfLayout._success;
  }

  PdfColor _statusFill(PosInvoiceModel invoice) {
    final status = PosInvoiceFinancialBreakdown.status(invoice);
    return status.isDue
        ? const PdfColor.fromInt(0xFFFEE2E2)
        : const PdfColor.fromInt(0xFFDCFCE7);
  }

  BillSettings _getMetalConfig(MetalType metal) {
    return metalPrintSettings[metal] ?? BillSettings();
  }

  bool _showHsnCode(PosInvoiceModel invoice, BillSettings config) {
    return PosInvoiceTaxDisplayPolicy.shouldShowHsnCode(invoice, config);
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

  String _signedAmount(double value) {
    if (value < -posInvoiceMoneyEpsilon) return _amount(value.abs());
    return _amount(value);
  }

  String _amountPanelLabel(PosInvoiceModel invoice) => suppressPaymentSettlement
      ? 'UPDATED INVOICE TOTAL'
      : _isScopedSectionExcess(invoice)
          ? 'SECTION EXCESS'
          : invoice.netPayable < -posInvoiceMoneyEpsilon
              ? 'REFUND PAYABLE'
              : 'NET PAYABLE';

  bool _isScopedSectionExcess(PosInvoiceModel invoice) =>
      invoice.isMetalScopedCopy && invoice.netPayable < -posInvoiceMoneyEpsilon;

  String _paymentStatusLabel(PosInvoiceModel invoice) =>
      _isScopedSectionExcess(invoice)
          ? 'ADJUSTED'
          : PosInvoiceFinancialBreakdown.status(invoice).label;

  String _compact(double value) {
    final rounded = value.roundToDouble();
    if ((value - rounded).abs() < 0.0001) {
      return rounded.toStringAsFixed(0);
    }
    return value
        .toStringAsFixed(2)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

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
    return bytes == null ? null : pw.MemoryImage(bytes);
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
