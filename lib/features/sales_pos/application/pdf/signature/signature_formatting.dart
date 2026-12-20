part of '../pos_lotus_signature_invoice_pdf_layout.dart';

extension _SignatureFormatting on PosLotusSignatureInvoicePdfLayout {
  BillSettings _configFor(MetalType metal) {
    return metalPrintSettings[metal] ??
        BillSettings(showHsnCode: true, showMakingType: true);
  }

  bool _showHsnCode(PosInvoiceModel invoice, BillSettings config) {
    return PosInvoiceTaxDisplayPolicy.shouldShowHsnCode(invoice, config);
  }

  List<TradeInItemModel> _visibleTradeInItems(PosInvoiceModel invoice) {
    return invoice.tradeInItems
        .where((item) => _configFor(item.metal).showExchangeBreakdown)
        .toList(growable: false);
  }

  List<String> _addressLines(PosInvoiceModel invoice) {
    final address = _fallback(
      invoice.shopPrintValue('business_address'),
      invoice.printShopAddress,
    );
    if (address.trim().isEmpty) return const [];

    final parts = address
        .split(',')
        .map(_clean)
        .where((part) => part.isNotEmpty)
        .where((part) => part.toLowerCase() != 'india')
        .toList(growable: false);

    if (parts.length <= 2) return [_formatAddressTail(parts)];

    final pincodeIndex = parts.indexWhere(
      (part) => RegExp(r'\d{6}').hasMatch(part),
    );
    if (pincodeIndex > 1) {
      final splitAfter = pincodeIndex <= 3 ? 2 : pincodeIndex - 2;
      final firstLineParts = parts.take(splitAfter).toList();
      final secondLineParts = parts.skip(firstLineParts.length).toList();
      return [
        '${firstLineParts.join(', ')},',
        _formatAddressTail(secondLineParts),
      ];
    }

    final splitIndex = parts.length > 4 ? parts.length - 3 : parts.length - 2;
    return [
      '${parts.take(splitIndex).join(', ')},',
      _formatAddressTail(parts.skip(splitIndex).toList()),
    ];
  }

  String _shopPhoneLine(PosInvoiceModel invoice) {
    final primaryPhone = _fallback(
      invoice.shopPrintValue('mobile_number'),
      invoice.printShopPhone,
    );
    final whatsapp = invoice.shopPrintValue('whatsapp_number');
    final customerCare = invoice.shopPrintValue('help_desk_number');
    final callValue = _formatPhone(primaryPhone);
    final whatsappValue = _formatPhone(whatsapp);
    final careValue = _formatPhone(customerCare);
    final primaryValue = callValue.isNotEmpty ? callValue : whatsappValue;
    final values = <String>[
      if (primaryValue.isNotEmpty) primaryValue,
      if (careValue.isNotEmpty && careValue != primaryValue) careValue,
    ];

    return values.join('  |  ');
  }

  String _shopEmailLine(PosInvoiceModel invoice) {
    final email = invoice.shopPrintValue('business_email');
    return email.trim();
  }

  String _shopGstinLine(PosInvoiceModel invoice) {
    if (!invoice.shouldPrintTaxRegistrationDetails) return '';
    final gstin = _fallback(
      invoice.printShopGstin,
      invoice.shopGstin,
    );
    if (gstin.trim().isEmpty ||
        gstin.trim().toLowerCase() == 'not registered') {
      return '';
    }
    return gstin.trim();
  }

  String _shopBisLine(PosInvoiceModel invoice) {
    final value = PosInvoiceShopPrintBlocks.bisRegistrationNumber(invoice);
    if (value.isEmpty) return '';
    return 'BIS Registration Number: $value';
  }

  String _formatAddressTail(List<String> parts) {
    final cleaned = parts.map(_clean).where((part) => part.isNotEmpty).toList();
    if (cleaned.isEmpty) return '';
    final pincodeIndex =
        cleaned.indexWhere((part) => RegExp(r'\d{6}').hasMatch(part));
    if (pincodeIndex > 0) {
      final prefix = cleaned.take(pincodeIndex).join(', ');
      return '$prefix - ${cleaned.skip(pincodeIndex).join(', ')}';
    }
    return cleaned.join(', ');
  }

  String _formatCustomerAddress(String value) {
    return _formatAddressTail(
      value
          .split(',')
          .map(_clean)
          .where((part) => part.isNotEmpty)
          .toList(growable: false),
    );
  }

  String _formatPhone(String value) {
    final cleaned = _clean(value);
    if (cleaned.isEmpty) return '';
    final digits = cleaned.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) {
      return '+91 ${digits.substring(0, 5)} ${digits.substring(5)}';
    }
    if (digits.length == 12 && digits.startsWith('91')) {
      return '+91 ${digits.substring(2, 7)} ${digits.substring(7)}';
    }
    return cleaned;
  }

  List<String> _policyLines(PosInvoiceModel invoice) {
    return _policyEntries(invoice)
        .expand((entry) => PosInvoicePolicyCopy.lines(entry.body))
        .where((line) => line.trim().isNotEmpty)
        .toList(growable: false);
  }

  List<PosInvoicePolicyEntry> _policyEntries(PosInvoiceModel invoice) {
    return PosInvoicePolicyCopy.entries(
      invoice: invoice,
      scopeService: scopeService,
      metalPrintSettings: metalPrintSettings,
    );
  }

  BillSettings _primaryConfig(PosInvoiceModel invoice) {
    final metals = scopeService.collectMetals(invoice);
    if (metals.isEmpty) return BillSettings();
    return _configFor(metals.first);
  }

  String _footerMessage(PosInvoiceModel invoice) {
    final config = _primaryConfig(invoice);
    if (!config.printFooterMessage) return '';
    return config.footerMessage.trim();
  }

  List<String> _splitFooterLines(String value) {
    return value
        .replaceAll('\r\n', '\n')
        .split('\n')
        .map(_clean)
        .where((line) => line.isNotEmpty)
        .toList(growable: false);
  }

  String _invoiceTitle(PosInvoiceModel invoice) {
    return invoice.billType == BillType.gst ? 'TAX INVOICE' : 'SALES INVOICE';
  }

  pw.Widget _duplicateWatermark({required double fontSize}) {
    return pw.Transform.rotate(
      angle: 0.785,
      child: pw.Text(
        'DUPLICATE',
        style: pw.TextStyle(
          color: PdfColors.grey300,
          fontSize: fontSize,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
    );
  }

  String _metalInvoiceLabel(PosInvoiceModel invoice) {
    final metals = scopeService.collectMetals(invoice);
    if (metals.length == 1) {
      return '${metals.first.displayName.toUpperCase()} INVOICE';
    }
    return 'JEWELLERY INVOICE';
  }

  String _stateText(PosInvoiceModel invoice) {
    return _fallback(invoice.placeOfSupply, invoice.customerStateCode);
  }

  String _dueDate(PosInvoiceModel invoice) {
    final date = invoice.promiseDate;
    return date == null
        ? '-'
        : PosLotusSignatureInvoicePdfLayout._dateFormat.format(date);
  }

  String _description(SaleItemModel item, BillSettings config) {
    final parts = <String>[
      _fallback(item.descCtrl.text, item.metal.displayName),
      if (config.showHuid && item.huidText.trim().isNotEmpty)
        'HUID ${item.huidText.trim()}',
      if (PosInvoiceQuantityText.showInDescription(item, config.showPcs))
        PosInvoiceQuantityText.format(item),
    ];
    return parts.join(' | ');
  }

  String _hsn(SaleItemModel item) {
    final value = item.invoiceHsnCode?.trim() ?? '';
    return value.isEmpty ? '-' : value;
  }

  String _making(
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

  String _weight(String value) {
    final number = double.tryParse(value.trim());
    if (number == null) return _fallback(value, '-');
    return '${PosInvoicePdfValueFormatter.grams(number)} g';
  }

  String _amount(double value) => PosInvoicePdfValueFormatter.rupees(value);

  String _plainAmount(double value) =>
      PosInvoicePdfValueFormatter.amount(value);

  String _summaryAmount(PosInvoiceAmountSummaryEntry row) {
    final prefix = row.isDeduction ? '- ' : '';
    return '$prefix${_amount(row.amount.abs())}';
  }

  String _firstBrandWord(String value) {
    final words = value.trim().split(RegExp(r'\s+'));
    return words.isEmpty || words.first.isEmpty
        ? 'LOTUS'
        : words.first.toUpperCase();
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

  String _fallback(String value, String fallback) {
    final cleaned = _clean(value);
    return cleaned.isEmpty ? fallback : cleaned;
  }

  String _clean(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), ' ');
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
