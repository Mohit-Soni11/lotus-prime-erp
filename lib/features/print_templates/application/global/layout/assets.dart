part of '../lotus_print_template_renderer_registry.dart';

pw.Widget _brandMark(LotusPrintableDocument document) {
  final profile = document.profile;
  final logo = _loadLogoImage(document.shopProfile.logoPath);
  if (logo != null) {
    return pw.Container(
      height: 94,
      width: 104,
      alignment: pw.Alignment.center,
      child: pw.Image(logo, fit: pw.BoxFit.contain),
    );
  }
  final shopName = _shopName(document);
  if (shopName.isEmpty) {
    return pw.SizedBox(height: 94, width: 104);
  }
  return pw.Column(
    mainAxisAlignment: pw.MainAxisAlignment.center,
    children: [
      pw.Container(
        width: 46,
        height: 46,
        alignment: pw.Alignment.center,
        decoration: pw.BoxDecoration(
          border: pw.Border.all(color: profile.accentColor, width: 1),
          shape: pw.BoxShape.circle,
        ),
        child: pw.Text(
          _initials(shopName),
          style: pw.TextStyle(
            fontSize: 17,
            fontWeight: pw.FontWeight.bold,
            color: profile.accentColor,
          ),
        ),
      ),
      pw.SizedBox(height: 8),
      pw.Text(
        _firstBrandWord(shopName),
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: 19,
          fontWeight: pw.FontWeight.bold,
          letterSpacing: 1.2,
          color: profile.accentColor,
        ),
      ),
      pw.Text(
        'JEWELLERS',
        textAlign: pw.TextAlign.center,
        style: pw.TextStyle(
          fontSize: 7.5,
          letterSpacing: 2,
          color: profile.accentColor,
        ),
      ),
    ],
  );
}

pw.Widget _iconBadge(
  String iconKey,
  PrintTemplatePdfProfile profile, {
  double size = 19,
  double padding = 3.2,
}) {
  return pw.Container(
    width: size,
    height: size,
    alignment: pw.Alignment.center,
    decoration: pw.BoxDecoration(
      border: pw.Border.all(color: profile.accentColor, width: 0.7),
      borderRadius: pw.BorderRadius.circular(3),
    ),
    child: pw.Padding(
      padding: pw.EdgeInsets.all(padding),
      child: pw.SvgImage(svg: _headerIconSvg(iconKey)),
    ),
  );
}

pw.MemoryImage? _loadLogoImage(String? rawPath) {
  final path = rawPath?.trim() ?? '';
  if (path.isEmpty) return null;
  try {
    final file = File(path);
    if (!file.existsSync()) {
      AppLogger.warning('Print image is unavailable: $path');
      return null;
    }
    return pw.MemoryImage(file.readAsBytesSync());
  } catch (error, stackTrace) {
    AppLogger.warning(
      'Print image could not be loaded: $path',
      error: error,
      stackTrace: stackTrace,
    );
    return null;
  }
}

pw.Widget _missingPhotoPlaceholder({
  required double width,
  required double height,
}) {
  return pw.Container(
    width: width,
    height: height,
    alignment: pw.Alignment.center,
    child: pw.Text(
      'Photo unavailable',
      textAlign: pw.TextAlign.center,
      style: pw.TextStyle(
        color: _lotusDetailDangerTextColor,
        fontSize: 7,
        fontWeight: pw.FontWeight.bold,
      ),
    ),
  );
}

String _shopName(LotusPrintableDocument document) {
  final name = document.shopProfile.invoiceHeaderName.trim();
  if (name.isNotEmpty) return name;
  return document.useFallbackShopName ? 'Lotus ERP' : '';
}

bool _hasPanelDetails(LotusPrintablePanel panel) {
  return panel.photoPath.trim().isNotEmpty ||
      panel.details.any((detail) => detail.value.trim().isNotEmpty);
}

String _shopPhoneLine(LotusPrintableDocument document) {
  final primary = document.shopProfile.primaryPhone.trim();
  final helpDesk = document.shopProfile.valueOf('help_desk_number').trim();
  final phones = <String>[
    if (primary.isNotEmpty) _formatPhone(primary),
    if (helpDesk.isNotEmpty && _digitsOnly(helpDesk) != _digitsOnly(primary))
      _formatPhone(helpDesk),
  ];
  return phones.join('  |  ');
}

String _formatPhone(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty || trimmed.startsWith('+')) return trimmed;
  final digits = _digitsOnly(trimmed);
  if (digits.length == 10) return '+91 $digits';
  return trimmed;
}

String _compact(String value) {
  return value.replaceAll(RegExp(r'\s+'), ' ').trim();
}

String _digitsOnly(String value) {
  return value.replaceAll(RegExp(r'\D'), '');
}

String _initials(String value) {
  final words = value
      .split(RegExp(r'\s+'))
      .where((word) => word.trim().isNotEmpty)
      .toList(growable: false);
  if (words.isEmpty) return 'LE';
  if (words.length == 1) {
    return words.first
        .substring(0, words.first.length.clamp(1, 2))
        .toUpperCase();
  }
  return '${words.first[0]}${words[1][0]}'.toUpperCase();
}

String _firstBrandWord(String value) {
  final words = value
      .split(RegExp(r'\s+'))
      .where((word) => word.trim().isNotEmpty)
      .toList(growable: false);
  return words.isEmpty ? 'LOTUS' : words.first.toUpperCase();
}

String _sectionIconKey(String title) {
  final normalized = title.toLowerCase();
  if (normalized.contains('seller') || normalized.contains('bill')) {
    return 'customer';
  }
  if (normalized.contains('voucher') || normalized.contains('invoice')) {
    return 'invoice';
  }
  if (normalized.contains('item')) return 'items';
  if (normalized.contains('payout') || normalized.contains('payment')) {
    return 'payment';
  }
  if (normalized.contains('amount')) return 'amount';
  if (normalized.contains('terms')) return 'policy';
  return 'invoice';
}

bool _isGirviDocument(LotusPrintableDocument document) {
  return document.title.toLowerCase().contains('girvi') ||
      document.badgeLabel.toLowerCase().contains('girvi') ||
      document.itemTable.title.toLowerCase().contains('pledged');
}

String _headerIconSvg(String iconKey) {
  const stroke = '#B8781A';
  switch (iconKey) {
    case 'location':
      return '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 21s6-5.2 6-11a6 6 0 0 0-12 0c0 5.8 6 11 6 11z"/><circle cx="12" cy="10" r="2.2"/></svg>';
    case 'phone':
      return '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M22 16.9v3a2 2 0 0 1-2.2 2 19.7 19.7 0 0 1-8.6-3.1 19.1 19.1 0 0 1-5.9-5.9A19.7 19.7 0 0 1 2.2 4.2 2 2 0 0 1 4.2 2h3a2 2 0 0 1 2 1.7c.1 1 .4 2 .7 2.8a2 2 0 0 1-.5 2.1L8.1 9.9a16 16 0 0 0 6 6l1.3-1.3a2 2 0 0 1 2.1-.5c.9.3 1.8.6 2.8.7A2 2 0 0 1 22 16.9z"/></svg>';
    case 'mail':
      return '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="5" width="18" height="14" rx="2"/><path d="m3 7 9 6 9-6"/></svg>';
    case 'gst':
      return '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="3" width="16" height="18" rx="2"/><path d="M8 8h8"/><path d="M8 12h8"/><path d="M8 16h4"/></svg>';
    case 'customer':
      return '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 21a8 8 0 0 0-16 0"/><circle cx="12" cy="7" r="4"/></svg>';
    case 'calendar':
      return '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="5" width="18" height="16" rx="2"/><path d="M16 3v4"/><path d="M8 3v4"/><path d="M3 10h18"/></svg>';
    case 'status':
      return '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="9"/><path d="m8 12 2.5 2.5L16 9"/></svg>';
    case 'items':
      return '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="m21 8-9-5-9 5 9 5 9-5z"/><path d="M3 8v8l9 5 9-5V8"/><path d="M12 13v8"/></svg>';
    case 'payment':
      return '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="6" width="18" height="12" rx="2"/><path d="M3 10h18"/><path d="M7 15h4"/></svg>';
    case 'amount':
      return '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="4" y="3" width="16" height="18" rx="2"/><path d="M8 8h8"/><path d="M8 12h8"/><path d="M8 16h5"/></svg>';
    case 'policy':
      return '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M7 3h10l3 3v15H4V3h3z"/><path d="M16 3v4h4"/><path d="M8 11h8"/><path d="M8 15h6"/></svg>';
    case 'invoice':
    default:
      return '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M7 3h10l3 3v15H4V3h3z"/><path d="M16 3v4h4"/><path d="M8 11h8"/><path d="M8 15h6"/></svg>';
  }
}
