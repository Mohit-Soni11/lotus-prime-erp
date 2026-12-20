import 'dart:io';
import 'dart:typed_data';

import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../core/pdf/lotus_pdf_theme.dart';
import '../../models/girvi/girvi_account_lifecycle_summary.dart';
import '../../models/girvi/girvi_invoice_branding.dart';
import '../../models/girvi/girvi_loan_model.dart';
import '../../repositories/girvi/girvi_details_repository.dart';

part 'girvi_payment_record_pdf_helpers.dart';
part 'payment_record/record_header.dart';
part 'payment_record/loan_details.dart';
part 'payment_record/payment_table.dart';
part 'payment_record/pledged_items.dart';

class GirviPaymentRecordPdfService {
  static final _moneyFormat = NumberFormat('#,##,##0.00', 'en_IN');
  static final _dateFormat = DateFormat('dd MMM yyyy');
  static final _dateTimeFormat = DateFormat('dd MMM yyyy, hh:mm a');

  static const _navy = PdfColor.fromInt(0xFF172437);
  static const _gold = PdfColor.fromInt(0xFFC89421);
  static const _goldLight = PdfColor.fromInt(0xFFFBF6E9);
  static const _ink = PdfColor.fromInt(0xFF172033);
  static const _muted = PdfColor.fromInt(0xFF111111);
  static const _line = PdfColor.fromInt(0xFFB8C0CC);
  static const _rowTint = PdfColor.fromInt(0xFFF3F6FA);
  static const _success = PdfColor.fromInt(0xFF047857);
  static const _warning = PdfColor.fromInt(0xFFB7791F);
  static const _danger = PdfColor.fromInt(0xFFB91C1C);

  Future<Uint8List> build({
    required GirviLoanWithCustomer account,
    required List<GirviPaymentModel> payments,
    GirviLoanDetails? details,
    GirviInvoiceBranding branding = GirviInvoiceBranding.fallback,
  }) async {
    final brandLogo = _loadBrandLogo(branding);
    final photos = loadPaymentRecordItemPhotos(account, details);
    final sortedPayments = List<GirviPaymentModel>.from(payments)
      ..sort((a, b) {
        final byDate = a.paymentDate.compareTo(b.paymentDate);
        if (byDate != 0) return byDate;
        return a.id.compareTo(b.id);
      });

    final pdf = pw.Document(
      theme: await LotusPdfTheme.reportTheme(),
      title: 'Girvi Payment Record ${account.loan.ticketNo}',
      author: branding.printShopName,
      creator: branding.printShopName,
      subject: 'Pledge account payment record',
    );

    pdf.addPage(
      pw.MultiPage(
        pageTheme: const pw.PageTheme(
          pageFormat: PdfPageFormat.a4,
          margin: pw.EdgeInsets.fromLTRB(28, 24, 28, 22),
        ),
        footer: (context) => buildPaymentRecordFooter(context, branding),
        build: (_) {
          final widgets = <pw.Widget>[
            _buildHeroHeader(account, branding, brandLogo),
            pw.SizedBox(height: 10),
            _buildCustomerAndLoanPanel(account),
            pw.SizedBox(height: 12),
            _buildSectionHeading(
              title: 'PLEDGED ITEMS',
              subtitle: _pledgedItemsSubtitle(account, details),
            ),
            pw.SizedBox(height: 8),
            _buildPledgedItemsTable(account, details),
          ];

          if (photos.isNotEmpty) {
            widgets
              ..add(pw.SizedBox(height: 12))
              ..add(pw.NewPage(freeSpace: 140))
              ..add(
                _buildSectionHeading(
                  title: 'PLEDGED ITEM PHOTOS',
                  subtitle: 'Photos attached with this pledge account',
                ),
              )
              ..add(pw.SizedBox(height: 8))
              ..add(buildPaymentRecordPhotoSection(photos));
          }

          widgets
            ..add(pw.SizedBox(height: 12))
            ..add(pw.NewPage(freeSpace: 155))
            ..add(
              _buildSectionHeading(
                title: 'PAYMENT RECORD',
                subtitle:
                    '${sortedPayments.length} date-wise payment entr${sortedPayments.length == 1 ? 'y' : 'ies'}',
              ),
            )
            ..add(pw.SizedBox(height: 8))
            ..add(_buildFinancialStrip(account, sortedPayments))
            ..add(pw.SizedBox(height: 8))
            ..addAll(_buildPaymentRecord(sortedPayments))
            ..add(pw.SizedBox(height: 14))
            ..add(pw.NewPage(freeSpace: 115))
            ..add(_buildSettlementDeliveryPanel(account))
            ..add(pw.SizedBox(height: 8))
            ..add(buildPaymentRecordSignatureBlock());

          return widgets;
        },
      ),
    );

    return pdf.save();
  }

  pw.MemoryImage? _loadBrandLogo(GirviInvoiceBranding branding) {
    final path = branding.logoPath?.trim() ?? '';
    if (path.isEmpty) return null;
    final file = File(path);
    if (!file.existsSync()) return null;
    try {
      return pw.MemoryImage(file.readAsBytesSync());
    } catch (_) {
      return null;
    }
  }
}

class _PledgedPaymentRecordItem {
  final int serialNo;
  final String metal;
  final String itemName;
  final int pieces;
  final String purity;
  final double grossWeight;
  final double lessWeight;
  final double netWeight;

  const _PledgedPaymentRecordItem({
    required this.serialNo,
    required this.metal,
    required this.itemName,
    required this.pieces,
    required this.purity,
    required this.grossWeight,
    required this.lessWeight,
    required this.netWeight,
  });
}

class _PaymentRecordPhoto {
  final int serialNo;
  final String title;
  final pw.MemoryImage image;

  const _PaymentRecordPhoto({
    required this.serialNo,
    required this.title,
    required this.image,
  });
}
