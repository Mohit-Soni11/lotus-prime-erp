part of '../pos_lotus_signature_invoice_pdf_layout.dart';

extension _SignatureIcons on PosLotusSignatureInvoicePdfLayout {
  pw.Widget _headerIconBadge(String iconKey) {
    return pw.Container(
      width: 18,
      height: 18,
      alignment: pw.Alignment.center,
      decoration: pw.BoxDecoration(
        border: pw.Border.all(
            color: PosLotusSignatureInvoicePdfLayout._gold, width: 0.8),
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Padding(
        padding: const pw.EdgeInsets.all(3),
        child: pw.SvgImage(svg: _headerIconSvg(iconKey)),
      ),
    );
  }

  pw.Widget _detailIconBadge(String iconKey) {
    return pw.Container(
      width: 19,
      height: 19,
      alignment: pw.Alignment.center,
      decoration: pw.BoxDecoration(
        border: pw.Border.all(
            color: PosLotusSignatureInvoicePdfLayout._gold, width: 0.7),
        borderRadius: pw.BorderRadius.circular(3),
      ),
      child: pw.Padding(
        padding: const pw.EdgeInsets.all(3.2),
        child: pw.SvgImage(svg: _headerIconSvg(iconKey)),
      ),
    );
  }

  String _sectionIconSvg(String title) {
    final normalized = title.toLowerCase();
    if (normalized.contains('bill')) return _headerIconSvg('customer');
    if (normalized.contains('invoice')) return _headerIconSvg('invoice');
    if (normalized.contains('item')) return _headerIconSvg('items');
    if (normalized.contains('payment')) return _headerIconSvg('payment');
    if (normalized.contains('amount')) return _headerIconSvg('amount');
    if (normalized.contains('settlement')) return _headerIconSvg('settlement');
    if (normalized.contains('terms')) return _headerIconSvg('policy');
    return _headerIconSvg('invoice');
  }

  String _headerIconSvg(String iconKey) {
    const stroke = '#B8781A';
    switch (iconKey) {
      case 'location':
        return '''
<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <path d="M12 21s6-5.2 6-11a6 6 0 0 0-12 0c0 5.8 6 11 6 11z"/>
  <circle cx="12" cy="10" r="2.2"/>
</svg>
''';
      case 'phone':
        return '''
<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <path d="M22 16.9v3a2 2 0 0 1-2.2 2 19.7 19.7 0 0 1-8.6-3.1 19.1 19.1 0 0 1-5.9-5.9A19.7 19.7 0 0 1 2.2 4.2 2 2 0 0 1 4.2 2h3a2 2 0 0 1 2 1.7c.1 1 .4 2 .7 2.8a2 2 0 0 1-.5 2.1L8.1 9.9a16 16 0 0 0 6 6l1.3-1.3a2 2 0 0 1 2.1-.5c.9.3 1.8.6 2.8.7A2 2 0 0 1 22 16.9z"/>
</svg>
''';
      case 'care':
        return '''
<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <path d="M4 14v-2a8 8 0 0 1 16 0v2"/>
  <path d="M18 19c0 1.1-.9 2-2 2h-4"/>
  <rect x="3" y="12" width="4" height="6" rx="1.5"/>
  <rect x="17" y="12" width="4" height="6" rx="1.5"/>
</svg>
''';
      case 'mail':
        return '''
<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <rect x="3" y="5" width="18" height="14" rx="2"/>
  <path d="m3 7 9 6 9-6"/>
</svg>
''';
      case 'gst':
        return '''
<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <rect x="4" y="3" width="16" height="18" rx="2"/>
  <path d="M8 8h8"/>
  <path d="M8 12h8"/>
  <path d="M8 16h4"/>
</svg>
''';
      case 'customer':
        return '''
<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <path d="M20 21a8 8 0 0 0-16 0"/>
  <circle cx="12" cy="7" r="4"/>
</svg>
''';
      case 'invoice':
        return '''
<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <path d="M7 3h10l3 3v15H4V3h3z"/>
  <path d="M16 3v4h4"/>
  <path d="M8 11h8"/>
  <path d="M8 15h6"/>
</svg>
''';
      case 'calendar':
        return '''
<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <rect x="3" y="5" width="18" height="16" rx="2"/>
  <path d="M16 3v4"/>
  <path d="M8 3v4"/>
  <path d="M3 10h18"/>
</svg>
''';
      case 'status':
        return '''
<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <circle cx="12" cy="12" r="9"/>
  <path d="m8 12 2.5 2.5L16 9"/>
</svg>
''';
      case 'items':
        return '''
<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <path d="m21 8-9-5-9 5 9 5 9-5z"/>
  <path d="M3 8v8l9 5 9-5V8"/>
  <path d="M12 13v8"/>
</svg>
''';
      case 'payment':
        return '''
<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <rect x="3" y="6" width="18" height="12" rx="2"/>
  <path d="M3 10h18"/>
  <path d="M7 15h4"/>
</svg>
''';
      case 'amount':
        return '''
<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <rect x="4" y="3" width="16" height="18" rx="2"/>
  <path d="M8 8h8"/>
  <path d="M8 12h8"/>
  <path d="M8 16h5"/>
</svg>
''';
      case 'settlement':
        return '''
<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <path d="M7 7h10"/>
  <path d="m14 4 3 3-3 3"/>
  <path d="M17 17H7"/>
  <path d="m10 14-3 3 3 3"/>
  <path d="M6.5 7 8 5.5 9.5 7 8 8.5 6.5 7z"/>
  <path d="M14.5 17 16 15.5 17.5 17 16 18.5 14.5 17z"/>
</svg>
''';
      case 'policy':
        return '''
<svg width="22" height="22" viewBox="0 0 64 64" fill="none" stroke="$stroke" stroke-width="4.2" stroke-linecap="round" stroke-linejoin="round">
  <path d="M19 10h21l9 9v31H19V10z"/>
  <path d="M40 10v10h9"/>
  <path d="M25 28h17"/>
  <path d="M25 36h13"/>
  <path d="M40 34l8-3 8 3v7.5c0 5.8-3.6 9.8-8 11.5-4.4-1.7-8-5.7-8-11.5V34z"/>
  <path d="m44.5 42 2.4 2.5 5-5.5"/>
</svg>
''';
      case 'policy_return':
        return '''
<svg width="22" height="22" viewBox="0 0 64 64" fill="none" stroke="$stroke" stroke-width="5" stroke-linecap="round" stroke-linejoin="round">
  <path d="M19 26h26"/>
  <path d="M37 16l10 10-10 10"/>
  <path d="M45 38H19"/>
  <path d="M27 28 17 38l10 10"/>
</svg>
''';
      case 'policy_buyback':
        return '''
<svg width="22" height="22" viewBox="0 0 64 64" fill="none" stroke="$stroke" stroke-width="4.6" stroke-linecap="round" stroke-linejoin="round">
  <path d="M17 22h30"/>
  <path d="M39 13l10 9-10 9"/>
  <path d="M47 42H17"/>
  <path d="M25 33 15 42l10 9"/>
  <circle cx="32" cy="32" r="10"/>
  <path d="M27 25h11"/>
  <path d="M27 30h11"/>
  <path d="M29 25c7.5 0 7.5 10 0 10"/>
  <path d="M29 35l8 8"/>
</svg>
''';
      default:
        return '''
<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="$stroke" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
  <circle cx="12" cy="12" r="8"/>
</svg>
''';
    }
  }

  pw.Widget _headerText(
    String value, {
    bool strong = false,
    PdfColor? color,
  }) {
    return pw.Text(
      value,
      maxLines: 1,
      overflow: pw.TextOverflow.clip,
      style: pw.TextStyle(
        fontSize: 10.2,
        fontWeight: strong ? pw.FontWeight.bold : pw.FontWeight.bold,
        color: color ?? PosLotusSignatureInvoicePdfLayout._ink,
      ),
    );
  }
}
