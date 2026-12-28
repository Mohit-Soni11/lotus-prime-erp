import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';

import 'economy_invoice_style.dart';
import 'pos_invoice_financial_breakdown.dart';
import 'pos_invoice_tax_display_policy.dart';
import 'signature/signature_style.dart';

enum InvoiceDetailsStyle { standard, economy, signature }

/// Keep the field order and visibility consistent across A4 templates.
class PosInvoiceDetails {
  PosInvoiceDetails._();

  static const dueRed = PdfColor.fromInt(0xFFB91C1C);
  static const paidGreen = PdfColor.fromInt(0xFF166534);

  static PdfColor statusColor(PosInvoiceModel invoice) =>
      switch (invoice.paymentStatus) {
        PaymentStatus.paid => paidGreen,
        PaymentStatus.due => dueRed,
        PaymentStatus.credit => PdfColors.black,
      };

  static PdfColor appliedColor(PosInvoiceModel invoice) =>
      invoice.paymentStatus == PaymentStatus.paid ? paidGreen : PdfColors.black;

  static final _text = pw.TextStyle(
    fontSize: 9.1,
    fontWeight: pw.FontWeight.bold,
    color: PdfColors.black,
  );

  static pw.Widget build(
    PosInvoiceModel invoice, {
    required DateFormat dateFormat,
    InvoiceDetailsStyle style = InvoiceDetailsStyle.standard,
    required String? paymentStatus,
  }) {
    final signature = style == InvoiceDetailsStyle.signature;
    final economy = style == InvoiceDetailsStyle.economy;
    final supply = PosInvoiceSupply.fromInvoice(invoice);
    final gst = invoice.billType == BillType.gst;
    final due =
        paymentStatus != null && invoice.paymentStatus == PaymentStatus.due;
    final promise = invoice.promiseDate;

    return pw.Column(
      children: [
        // A wrapped address must not stretch the spacing between invoice fields.
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            _column('CUSTOMER DETAILS',
                style: style,
                left: signature
                    ? 0
                    : economy
                        ? 8
                        : 12,
                lines: [
                  _line(
                      'Customer',
                      invoice.customerName.trim().isEmpty
                          ? 'Walk-in Customer'
                          : invoice.customerName),
                  if (invoice.customerMobile.trim().isNotEmpty)
                    _line('Mobile', invoice.customerMobile),
                  if (supply.address.isNotEmpty)
                    _line(supply.addressLabel, supply.address),
                  if (invoice.customerPan.trim().isNotEmpty)
                    _line('PAN', invoice.customerPan),
                  if (invoice.customerAadhaar.trim().isNotEmpty)
                    _line('Aadhaar', invoice.customerAadhaar),
                  if (gst && invoice.customerGstin.trim().isNotEmpty)
                    _line('GSTIN', invoice.customerGstin),
                ]),
            pw.SizedBox(width: signature ? 26 : 8),
            _column('INVOICE DETAILS',
                style: style,
                left: signature
                    ? 0
                    : economy
                        ? 20
                        : 34,
                lines: [
                  _line('Invoice No.', invoice.invoiceNumber, right: true),
                  _line('Invoice Date', dateFormat.format(invoice.invoiceDate),
                      right: true),
                  if (paymentStatus != null)
                    _line('Payment Status', paymentStatus,
                        right: true, color: statusColor(invoice)),
                  if (due && promise != null)
                    _line(PosInvoiceFinancialBreakdown.paymentDueBy,
                        dateFormat.format(promise),
                        right: true, color: dueRed),
                  if (supply.place.isNotEmpty)
                    _line('Place of Supply', supply.place, right: true),
                ]),
          ],
        ),
        if (!signature) ...[
          pw.SizedBox(height: 11),
          pw.Container(
              height: 0.65,
              color: economy ? EconomyInvoiceStyle.hairline : PdfColors.black),
        ],
      ],
    );
  }

  static pw.Widget _column(
    String title, {
    required double left,
    required InvoiceDetailsStyle style,
    required List<pw.Widget> lines,
  }) =>
      pw.Expanded(
        child: pw.Padding(
          padding: pw.EdgeInsets.only(left: left),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (style == InvoiceDetailsStyle.signature)
                SignatureStyle.heading(title, extend: true)
              else if (style == InvoiceDetailsStyle.economy)
                EconomyInvoiceStyle.heading(title)
              else
                pw.Text(title, style: _text.copyWith(fontSize: 9.2)),
              pw.SizedBox(height: 5),
              ...lines,
            ],
          ),
        ),
      );

  static pw.Widget _line(
    String label,
    String value, {
    bool right = false,
    PdfColor? color,
  }) {
    final name = pw.Text(label, style: _text);
    return pw.Padding(
      padding: const pw.EdgeInsets.only(top: 3, bottom: 1),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          right
              ? pw.Expanded(child: name)
              : pw.SizedBox(width: 86, child: name),
          pw.SizedBox(width: 8),
          pw.Expanded(
            child: pw.Text(
              value.trim(),
              textAlign: right ? pw.TextAlign.right : pw.TextAlign.left,
              style: color == null ? _text : _text.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
