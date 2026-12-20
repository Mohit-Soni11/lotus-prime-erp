part of 'sales_report_export_service.dart';

Future<String?> _saveCsv({
  required String dialogTitle,
  required String fileName,
  required String contents,
}) async {
  final path = await FilePicker.platform.saveFile(
    dialogTitle: dialogTitle,
    fileName: fileName,
    type: FileType.custom,
    allowedExtensions: const ['csv'],
    lockParentWindow: true,
  );
  if (path == null) return null;

  final exportPath = path.toLowerCase().endsWith('.csv') ? path : '$path.csv';
  await File(exportPath).writeAsString(contents);
  return exportPath;
}

Future<String?> _saveBytes({
  required String dialogTitle,
  required String fileName,
  required Uint8List bytes,
  required String extension,
}) async {
  final path = await FilePicker.platform.saveFile(
    dialogTitle: dialogTitle,
    fileName: fileName,
    type: FileType.custom,
    allowedExtensions: [extension],
    lockParentWindow: true,
  );
  if (path == null) return null;

  final normalizedExtension = '.$extension';
  final exportPath = path.toLowerCase().endsWith(normalizedExtension)
      ? path
      : '$path$normalizedExtension';
  await File(exportPath).writeAsBytes(bytes, flush: true);
  return exportPath;
}

Future<String?> _savePdf({
  required String dialogTitle,
  required String fileName,
  required Uint8List bytes,
}) async {
  final path = await FilePicker.platform.saveFile(
    dialogTitle: dialogTitle,
    fileName: fileName,
    type: FileType.custom,
    allowedExtensions: const ['pdf'],
    lockParentWindow: true,
  );
  if (path == null) return null;

  final exportPath = path.toLowerCase().endsWith('.pdf') ? path : '$path.pdf';
  await File(exportPath).writeAsBytes(bytes, flush: true);
  return exportPath;
}

Future<SalesReportExportIdentity> _loadIdentity() async {
  try {
    final profile =
        await ShopPrintInformationRepository().loadDocumentProfile();
    final shopName = profile.primaryName.trim();
    if (shopName.isEmpty) return SalesReportExportIdentity.fallback;
    return SalesReportExportIdentity(
      shopName: shopName,
      headerLines: _reportHeaderLines(profile),
    );
  } catch (_) {
    return SalesReportExportIdentity.fallback;
  }
}

List<String> _reportHeaderLines(ShopPrintDocumentProfile profile) {
  final lines = <String>[
    if (profile.primaryAddress.trim().isNotEmpty) profile.primaryAddress,
    if (profile.primaryPhone.trim().isNotEmpty)
      'Phone: ${profile.primaryPhone}',
    if (profile.gstin.trim().isNotEmpty) 'GSTIN: ${profile.gstin}',
  ];
  return lines;
}

SalesReportSnapshot _copySnapshot(
  SalesReportSnapshot snapshot, {
  List<SalesReportInvoiceRow>? invoices,
  List<SalesReportItemRow>? items,
}) {
  return SalesReportSnapshot(
    filter: snapshot.filter,
    summary: snapshot.summary,
    gstLiability: snapshot.gstLiability,
    metals: snapshot.metals,
    invoices: invoices ?? snapshot.invoices,
    items: items ?? snapshot.items,
    availableMetals: snapshot.availableMetals,
  );
}

String _fileName(
  SalesReportFilter filter,
  String prefix,
  String extension,
) {
  final name = SalesReportExportFormatters.filePart(prefix);
  final period = _periodFilePart(filter);
  return '$name-$period.$extension';
}

String _periodFilePart(SalesReportFilter filter) {
  final start = filter.startDate;
  final end = filter.endDate;
  if (_isFullCalendarMonth(filter)) {
    return SalesReportExportFormatters.filePart(
      DateFormat('MMMM yyyy').format(start),
    );
  }
  final startPart = DateFormat('dd MMM yyyy').format(start);
  final endPart = DateFormat('dd MMM yyyy').format(end);
  if (startPart == endPart) {
    return SalesReportExportFormatters.filePart(startPart);
  }
  return SalesReportExportFormatters.filePart('$startPart to $endPart');
}

bool _isFullCalendarMonth(SalesReportFilter filter) {
  final start = filter.startDate;
  final end = filter.endDate;
  final lastDay = DateTime(start.year, start.month + 1, 0).day;
  return start.day == 1 &&
      start.month == end.month &&
      start.year == end.year &&
      end.day == lastDay;
}
