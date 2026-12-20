part of 'pos_invoice_shop_print_blocks.dart';

String _fallbackQrPayload(
  PosInvoiceModel invoice,
  List<_SocialEntry> entries,
) {
  final website = entries.where((entry) => entry.platform.id == 'website');
  final preferred = [
    ...website,
    ...entries.where((entry) => entry.platform.id != 'website'),
  ].where((entry) => entry.value.trim().isNotEmpty);

  if (preferred.isNotEmpty) {
    return _normalizedSocialUrl(preferred.first);
  }

  final shopName = _shopName(invoice);
  return shopName.isEmpty ? 'Connect with us' : 'Connect with $shopName';
}

pw.Widget _linksSection(
  List<_SocialEntry> entries, {
  required PosInvoicePdfTextRenderer? textRenderer,
  required PdfColor borderColor,
  required bool compact,
}) {
  return pw.Container(
    width: double.infinity,
    padding: pw.EdgeInsets.symmetric(
      horizontal: compact ? 8 : 10,
      vertical: compact ? 6 : 8,
    ),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: borderColor, width: 0.7),
      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
    ),
    child: pw.Wrap(
      spacing: compact ? 8 : 12,
      runSpacing: 6,
      children: [
        for (final entry in entries)
          _socialChip(
            entry,
            textRenderer: textRenderer,
            compact: compact,
          ),
      ],
    ),
  );
}

pw.Widget _qrSection(
  PosInvoiceModel invoice, {
  required List<_SocialEntry> entries,
  required PosInvoicePdfTextRenderer? textRenderer,
  required PdfColor borderColor,
  required PdfColor accentColor,
  required bool compact,
}) {
  final shopName = _shopName(invoice);
  return pw.Container(
    width: double.infinity,
    padding: pw.EdgeInsets.symmetric(
      horizontal: compact ? 8 : 10,
      vertical: compact ? 6 : 8,
    ),
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: borderColor, width: 0.7),
      borderRadius: const pw.BorderRadius.all(pw.Radius.circular(5)),
    ),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Container(
          width: compact ? 42 : 50,
          height: compact ? 42 : 50,
          padding: const pw.EdgeInsets.all(3),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: borderColor, width: 0.6),
          ),
          child: pw.BarcodeWidget(
            barcode: pw.Barcode.qrCode(),
            data: PosInvoiceShopPrintBlocks.qrPayloadForInvoice(invoice),
            drawText: false,
            color: PdfColors.black,
            backgroundColor: PdfColors.white,
          ),
        ),
        pw.SizedBox(width: compact ? 8 : 11),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              _safeText(
                shopName.isEmpty ? 'Connect with us' : 'Connect with $shopName',
                textRenderer: textRenderer,
                maxWidth: 360,
                style: pw.TextStyle(
                  fontSize: compact ? 8.2 : 9,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.black,
                ),
              ),
              pw.SizedBox(height: 3),
              pw.Text(
                'Scan for official website and social channels.',
                style: pw.TextStyle(
                  fontSize: compact ? 7.2 : 7.8,
                  color: PdfColors.black,
                ),
              ),
              pw.SizedBox(height: 5),
              pw.Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final entry in entries.take(5))
                    pw.Container(
                      padding: const pw.EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 2.5,
                      ),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: accentColor, width: 0.45),
                        borderRadius:
                            const pw.BorderRadius.all(pw.Radius.circular(3)),
                      ),
                      child: pw.Text(
                        entry.platform.label,
                        style: pw.TextStyle(
                          fontSize: compact ? 6.6 : 7,
                          color: PdfColors.black,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

pw.Widget _socialChip(
  _SocialEntry entry, {
  required PosInvoicePdfTextRenderer? textRenderer,
  required bool compact,
}) {
  return pw.Container(
    constraints: pw.BoxConstraints(maxWidth: compact ? 158 : 205),
    child: pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Container(
          width: compact ? 13 : 15,
          height: compact ? 13 : 15,
          child: pw.SvgImage(svg: entry.platform.svg),
        ),
        pw.SizedBox(width: 4),
        pw.Text(
          '${entry.platform.label}: ',
          style: pw.TextStyle(
            fontSize: compact ? 6.8 : 7.4,
            color: PdfColors.black,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.Flexible(
          child: _safeText(
            entry.value,
            textRenderer: textRenderer,
            maxWidth: compact ? 96 : 130,
            maxLines: 1,
            overflow: pw.TextOverflow.clip,
            style: pw.TextStyle(
              fontSize: compact ? 6.8 : 7.4,
              color: PdfColors.black,
            ),
          ),
        ),
      ],
    ),
  );
}

List<_SocialEntry> _enabledSocialEntries(PosInvoiceModel invoice) {
  final entries = <_SocialEntry>[];
  for (final field in invoice.shopPrintFields) {
    if (!PosInvoiceShopPrintBlocks.socialFieldIds.contains(field.id)) continue;
    final platform = _platformFor(field.id);
    final value = field.value.trim();
    if (platform == null || value.isEmpty) continue;
    entries.add(_SocialEntry(platform: platform, value: value));
  }
  return entries;
}

List<_SocialEntry> _qrEntries(PosInvoiceModel invoice) {
  if (!_isQrEnabled(invoice)) return const [];

  final payload = invoice.shopPrintValue('social_media_qr').trim();
  final linksByPlatform = <String, String>{};
  for (final rawLine in payload.replaceAll('\r\n', '\n').split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    final separator = line.indexOf(':');
    if (separator <= 0) continue;
    final label = line.substring(0, separator).trim();
    final value = line.substring(separator + 1).trim();
    if (value.isEmpty) continue;
    final platform = _platformForLabel(label);
    if (platform == null) continue;
    linksByPlatform[platform.id] = value;
  }

  return [
    for (final platform in PosInvoiceShopPrintBlocks._socialPlatforms)
      _SocialEntry(
        platform: platform,
        value: linksByPlatform[platform.id] ?? '',
      ),
  ];
}

pw.Widget _safeText(
  String value, {
  required PosInvoicePdfTextRenderer? textRenderer,
  required pw.TextStyle style,
  required double maxWidth,
  int? maxLines,
  pw.TextOverflow? overflow,
}) {
  final renderer = textRenderer;
  if (renderer == null) {
    return pw.Text(
      value,
      style: style,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
  return renderer.text(
    value,
    style: style,
    maxWidth: maxWidth,
    maxLines: maxLines,
    overflow: overflow,
  );
}

String _normalizedSocialUrl(_SocialEntry entry) {
  final text = entry.value.trim();
  if (text.isEmpty) return text;
  if (text.startsWith(RegExp(r'https?://', caseSensitive: false))) {
    return text;
  }

  final handle = text.startsWith('@') ? text.substring(1) : text;
  switch (entry.platform.id) {
    case 'instagram':
      return 'https://instagram.com/$handle';
    case 'facebook':
      return 'https://facebook.com/$handle';
    case 'youtube':
      return text.startsWith('@')
          ? 'https://youtube.com/$text'
          : 'https://youtube.com/@$handle';
    case 'whatsapp_channel':
      if (text.startsWith(RegExp(r'whatsapp:', caseSensitive: false))) {
        return text;
      }
      if (text.startsWith('wa.me/') || text.startsWith('chat.whatsapp.com/')) {
        return 'https://$text';
      }
      return text;
  }
  return _normalizedUrl(text);
}

String _normalizedUrl(String value) {
  final text = value.trim();
  if (text.startsWith(RegExp(r'https?://', caseSensitive: false))) {
    return text;
  }
  if (text.startsWith('www.')) return 'https://$text';
  return text;
}

String _shopName(PosInvoiceModel invoice) {
  final printName = invoice.printShopName.trim();
  if (printName.isNotEmpty) return printName;
  return invoice.shopName.trim();
}

bool _isQrEnabled(PosInvoiceModel invoice) {
  return invoice.shopPrintFields.any((field) => field.id == 'social_media_qr');
}

_SocialPlatform? _platformFor(String id) {
  for (final platform in PosInvoiceShopPrintBlocks._socialPlatforms) {
    if (platform.id == id) return platform;
  }
  return null;
}

_SocialPlatform? _platformForLabel(String label) {
  final normalized = label.toLowerCase().replaceAll(RegExp(r'\s+'), '_');
  if (normalized == 'whatsapp_channel') {
    return _platformFor('whatsapp_channel');
  }
  for (final platform in PosInvoiceShopPrintBlocks._socialPlatforms) {
    if (platform.label.toLowerCase() == label.toLowerCase() ||
        platform.id == normalized) {
      return platform;
    }
  }
  return null;
}

String? _metalMappedValue(String rawValue, String metalName) {
  final normalizedMetal = _normalizeKey(metalName);
  for (final part in rawValue.split('|')) {
    final separator = part.indexOf(':');
    if (separator <= 0) continue;
    final key = _normalizeKey(part.substring(0, separator));
    final value = part.substring(separator + 1).trim();
    if (key == normalizedMetal && value.isNotEmpty) return value;
  }
  return null;
}

bool _hasMetalMappedEntries(String rawValue) {
  return rawValue.split('|').any((part) => part.trim().contains(':'));
}

String _normalizeKey(String value) {
  return value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '');
}
