import 'package:flutter/material.dart';
import 'package:lotus_erp/core/documents/issued_invoice_archive.dart';
import 'package:lotus_erp/core/documents/issued_pdf_preview_dialog.dart';

import '../../domain/metal_valuation_models.dart';

/// A walk-in sale has no customer profile to route through.
Future<void> previewWalkInInvoice(
    BuildContext context, SoldValuationRow row) async {
  try {
    final bytes = await const IssuedInvoiceArchive()
        .read(IssuedInvoiceKind.sales, row.billId, row.billNo);
    if (!context.mounted) return;
    if (bytes != null) {
      await showIssuedPdfPreview(
          context: context, title: 'Sales Bill ${row.billNo}', pdfBytes: bytes);
      return;
    }
  } catch (error) {
    debugPrint('Could not preview issued invoice: ${error.runtimeType}');
  }
  if (context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            'Original PDF unavailable for ${row.billNo}. Check Invoice Center.')));
  }
}
