import 'dart:typed_data';

import 'package:printing/printing.dart';
import 'package:lotus_erp/core/documents/issued_invoice_archive.dart';
import 'package:lotus_erp/features/sales_pos/application/documents/issued_sales_pdf_loader.dart';

import '../domain/invoice_center_models.dart';

class InvoiceCenterDocumentService {
  const InvoiceCenterDocumentService({
    IssuedInvoiceArchive archive = const IssuedInvoiceArchive(),
    IssuedSalesPdfLoader? salesPdfLoader,
  })  : _archive = archive,
        _salesPdfLoader = salesPdfLoader;

  final IssuedInvoiceArchive _archive;
  final IssuedSalesPdfLoader? _salesPdfLoader;

  Future<Uint8List?> readOriginal(InvoiceCenterRow row) {
    if (row.kind == InvoiceCenterDocumentKind.sales) {
      return (_salesPdfLoader ?? IssuedSalesPdfLoader(archive: _archive))
          .load(row.id, row.number);
    }
    return _archive.read(
      row.kind == InvoiceCenterDocumentKind.booking
          ? IssuedInvoiceKind.booking
          : IssuedInvoiceKind.returnVoucher,
      row.id,
      row.number,
    );
  }

  Future<Uint8List?> attachOriginal(
    InvoiceCenterRow row,
    Uint8List bytes,
  ) async {
    final kind = switch (row.kind) {
      InvoiceCenterDocumentKind.sales => IssuedInvoiceKind.sales,
      InvoiceCenterDocumentKind.booking => IssuedInvoiceKind.booking,
      InvoiceCenterDocumentKind.cancellation => IssuedInvoiceKind.returnVoucher,
    };
    await _archive.saveIfAbsent(kind, row.id, row.number, bytes);
    return readOriginal(row);
  }

  Future<bool> printOriginal(InvoiceCenterRow row, Uint8List bytes) =>
      Printing.layoutPdf(
        name: fileName(row),
        onLayout: (_) async => bytes,
      );

  Future<bool> shareOriginal(InvoiceCenterRow row, Uint8List bytes) =>
      Printing.sharePdf(bytes: bytes, filename: fileName(row));

  String fileName(InvoiceCenterRow row) {
    final safeNumber = row.number.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return '$safeNumber.pdf';
  }
}
