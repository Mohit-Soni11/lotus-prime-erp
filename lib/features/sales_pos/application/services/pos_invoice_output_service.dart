import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/printing/lotus_pdf_print_dispatcher.dart';
import '../../../../core/logging/app_logger.dart';
import '../../../../core/storage/app_temporary_files.dart';
import '../../domain/services/pos_invoice_file_naming.dart';
import '../../../../models/sales_orders/sales_pos_models/pos_invoice_model.dart';

class PosInvoiceOutputService {
  final LotusPdfPrintDispatcher _printDispatcher;
  final Future<ShareResult> Function(ShareParams)? _share;

  const PosInvoiceOutputService({
    LotusPdfPrintDispatcher printDispatcher = const LotusPdfPrintDispatcher(),
    Future<ShareResult> Function(ShareParams)? share,
  })  : _printDispatcher = printDispatcher,
        _share = share;

  Future<bool> printPdf({
    required BuildContext context,
    required Uint8List bytes,
    required PosInvoiceModel invoice,
    bool usePrinterSettings = true,
    LotusPrintColorMode colorMode = LotusPrintColorMode.color,
  }) {
    return _printPdfWithNamedOutput(
      context: context,
      bytes: bytes,
      invoice: invoice,
      usePrinterSettings: usePrinterSettings,
      colorMode: colorMode,
    );
  }

  Future<bool> _printPdfWithNamedOutput({
    required BuildContext context,
    required Uint8List bytes,
    required PosInvoiceModel invoice,
    required bool usePrinterSettings,
    required LotusPrintColorMode colorMode,
  }) async {
    final result = await _printDispatcher.dispatch(
      context: context,
      bytes: bytes,
      documentName: PosInvoiceFileNaming.pdfBaseName(invoice),
      outputFileName: buildExportFileName(invoice),
      printerPickerTitle: 'Select Invoice Printer',
      virtualSaveDialogTitle: 'Save Print Output As',
      usePrinterSettings: usePrinterSettings,
      colorMode: colorMode,
    );
    return result.completed;
  }

  Future<void> openWhatsAppInvoice(PosInvoiceModel invoice) async {
    final uri = buildWhatsAppUri(invoice);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw StateError('Could not open WhatsApp.');
    }
  }

  Future<bool> shareInvoicePdf({
    required PosInvoiceModel invoice,
    required Future<Uint8List> Function() buildPdfBytes,
  }) async {
    final bytes = await buildPdfBytes();
    final fileName = buildExportFileName(invoice);
    final pdfFile = await _writeTemporaryShareFile(fileName, bytes);
    final share = _share ?? SharePlus.instance.share;
    final result = await share(
      ShareParams(
        title: 'Share Invoice PDF',
        text: buildShareMessage(invoice),
        subject: 'Invoice ${invoice.invoiceNumber}',
        files: [
          XFile(
            pdfFile.path,
            mimeType: 'application/pdf',
            name: fileName,
          ),
        ],
        fileNameOverrides: [fileName],
      ),
    );

    // Closing the native sheet must never open another sheet or chat.
    return result.status != ShareResultStatus.dismissed;
  }

  Future<File> _writeTemporaryShareFile(
    String fileName,
    Uint8List bytes,
  ) async {
    return AppTemporaryFiles().writeShare(fileName, bytes);
  }

  Uri buildWhatsAppUri(PosInvoiceModel invoice) {
    final phone = invoice.customerMobile.replaceAll(RegExp(r'\D'), '');
    final cleanPhone = switch (phone) {
      _ when phone.startsWith('00') => phone.substring(2),
      _ when phone.length == 11 && phone.startsWith('0') =>
        '91${phone.substring(1)}',
      _
          when phone.length == 10 &&
              !invoice.customerMobile.trimLeft().startsWith('+') =>
        '91$phone',
      _ => phone,
    };
    if (!RegExp(r'^[1-9][0-9]{7,14}$').hasMatch(cleanPhone) ||
        RegExp(r'[^0-9+() .-]').hasMatch(invoice.customerMobile)) {
      throw const FormatException('Check the customer mobile number.');
    }
    return Uri.parse(
      'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(buildShareMessage(invoice))}',
    );
  }

  String buildShareMessage(PosInvoiceModel invoice) {
    final customerName =
        invoice.customerName.isNotEmpty ? invoice.customerName : 'Customer';
    return [
      'Dear $customerName,',
      '',
      'Thank you for shopping at *${invoice.shopName}*!',
      '',
      'Here are your invoice details:',
      '*Invoice No:* ${invoice.invoiceNumber}',
      '*Total Amount:* Rs ${invoice.netPayable.toStringAsFixed(2)}',
      '',
      'Visit again!',
    ].join('\n');
  }

  Future<String?> downloadPdf({
    required PosInvoiceModel invoice,
    required Future<Uint8List> Function() buildPdfBytes,
    String? fileName,
  }) async {
    try {
      final selectedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Export Invoice PDF',
        fileName: fileName ?? buildExportFileName(invoice),
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        lockParentWindow: true,
      );

      if (selectedPath == null) {
        AppLogger.debug('PDF export cancelled by user');
        return null;
      }

      final exportPath = selectedPath.toLowerCase().endsWith('.pdf')
          ? selectedPath
          : '$selectedPath.pdf';
      final file = File(exportPath);
      final parentDir = file.parent;
      if (!await parentDir.exists()) {
        await parentDir.create(recursive: true);
      }

      await file.writeAsBytes(await buildPdfBytes());
      AppLogger.debug('File successfully saved at: ${file.path}');
      return file.path;
    } catch (error) {
      AppLogger.error('Error saving file: $error');
      return null;
    }
  }

  String buildExportFileName(PosInvoiceModel invoice) {
    return PosInvoiceFileNaming.pdfFileName(invoice);
  }
}
