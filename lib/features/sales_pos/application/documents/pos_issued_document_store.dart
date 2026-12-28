import 'dart:typed_data';

import 'package:lotus_erp/core/documents/issued_invoice_archive.dart';

import '../pdf/pos_invoice_pdf_format_version.dart';

/// The issued sales document is the PDF snapshot approved in the POS preview.
class PosIssuedDocumentStore {
  const PosIssuedDocumentStore({
    IssuedInvoiceArchive archive = const IssuedInvoiceArchive(),
  }) : _archive = archive;

  final IssuedInvoiceArchive _archive;

  Future<Uint8List> issue({
    required int billId,
    required String billNo,
    required Uint8List previewBytes,
    required bool revision,
    required String templateId,
    required String format,
    required double paidAmount,
    required double dueAmount,
    String? customerAddress,
    bool recipientDetailsRequested = false,
  }) async {
    if (revision) {
      await _archive.saveRevision(
        IssuedInvoiceKind.sales,
        billId,
        billNo,
        previewBytes,
      );
    } else {
      await _archive.saveIfAbsent(
        IssuedInvoiceKind.sales,
        billId,
        billNo,
        previewBytes,
      );
    }
    await _archive.saveMetadata(
      IssuedInvoiceKind.sales,
      billId,
      billNo,
      {
        'templateId': templateId,
        if (customerAddress != null) 'customerAddress': customerAddress,
        'recipientDetailsRequested': recipientDetailsRequested,
        'format': format,
        'paidAmount': paidAmount,
        'dueAmount': dueAmount,
        'pdfFormatVersion': posInvoicePdfFormatVersion,
      },
    );
    return require(billId: billId, billNo: billNo);
  }

  Future<Uint8List?> read({
    required int billId,
    required String billNo,
  }) =>
      _archive.read(IssuedInvoiceKind.sales, billId, billNo);

  Future<Uint8List> require({
    required int billId,
    required String billNo,
  }) async {
    final bytes = await read(billId: billId, billNo: billNo);
    if (bytes == null) {
      throw StateError('The original issued sales PDF is unavailable.');
    }
    return bytes;
  }
}
