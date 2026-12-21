import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/widgets.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../logging/app_logger.dart';
import 'issued_pdf_print.dart';
import 'lotus_printer_picker.dart';
import 'monochrome_print.dart';

enum LotusPdfPrintResult {
  printed,
  savedVirtualOutput,
  cancelled,
  failed,
}

enum LotusPrintColorMode {
  color,
  blackAndWhite,
}

extension LotusPrintColorModeX on LotusPrintColorMode {
  String get label {
    return switch (this) {
      LotusPrintColorMode.color => 'Colour',
      LotusPrintColorMode.blackAndWhite => 'Black & White',
    };
  }

  OutputType get outputType {
    return switch (this) {
      LotusPrintColorMode.color => OutputType.generic,
      LotusPrintColorMode.blackAndWhite => OutputType.grayscale,
    };
  }
}

extension LotusPdfPrintResultX on LotusPdfPrintResult {
  String get feedback => switch (this) {
        LotusPdfPrintResult.printed => 'Sent to printer.',
        LotusPdfPrintResult.savedVirtualOutput => 'PDF saved to file.',
        LotusPdfPrintResult.cancelled =>
          'Printing cancelled. You can reprint this document.',
        LotusPdfPrintResult.failed =>
          'Printing could not be confirmed. Check the printer queue before retrying.',
      };

  bool get completed =>
      this == LotusPdfPrintResult.printed ||
      this == LotusPdfPrintResult.savedVirtualOutput;
}

class LotusPdfPrintDispatcher {
  const LotusPdfPrintDispatcher();

  Future<LotusPdfPrintResult> dispatch({
    required BuildContext context,
    required Uint8List bytes,
    required String documentName,
    required String outputFileName,
    required String printerPickerTitle,
    required String virtualSaveDialogTitle,
    bool usePrinterSettings = false,
    LotusPrintColorMode colorMode = LotusPrintColorMode.color,
  }) async {
    if (bytes.isEmpty) return LotusPdfPrintResult.failed;

    try {
      final media = issuedPageFormat(bytes);
      final useDriver = usePrinterSettings || media == null;
      final printer = await selectLotusPrinter(context, printerPickerTitle,
          format: media, useDriver: useDriver);
      if (printer == null) return LotusPdfPrintResult.cancelled;

      if (isVirtualPdfPrinter(printer)) {
        final saved = await _saveVirtualPrintOutput(
          bytes: bytes,
          fileName: outputFileName,
          dialogTitle: virtualSaveDialogTitle,
        );
        return saved
            ? LotusPdfPrintResult.savedVirtualOutput
            : LotusPdfPrintResult.cancelled;
      }

      final spoolCopy =
          Platform.isWindows && colorMode == LotusPrintColorMode.blackAndWhite
              ? await monochromePrintCopy(bytes)
              : bytes;
      final printed = await Future<bool>.sync(() => Printing.directPrintPdf(
            printer: printer,
            name: documentName,
            format: media ?? PdfPageFormat.standard,
            usePrinterSettings: useDriver,
            outputType: colorMode.outputType,
            onLayout: (_) async => spoolCopy,
          )).timeout(const Duration(minutes: 2));

      return printed ? LotusPdfPrintResult.printed : LotusPdfPrintResult.failed;
    } catch (error, stackTrace) {
      AppLogger.error(
        'LotusPdfPrintDispatcher.dispatch failed',
        error: error,
        stackTrace: stackTrace,
      );
      return LotusPdfPrintResult.failed;
    }
  }

  bool isVirtualPdfPrinter(Printer printer) => isFileDestination(printer);

  Future<bool> _saveVirtualPrintOutput({
    required Uint8List bytes,
    required String fileName,
    required String dialogTitle,
  }) async {
    final selectedPath = await FilePicker.platform.saveFile(
      dialogTitle: dialogTitle,
      fileName: _ensurePdfExtension(fileName),
      type: FileType.custom,
      allowedExtensions: const ['pdf'],
      lockParentWindow: true,
    );
    if (selectedPath == null) return false;

    final exportPath = _ensurePdfExtension(selectedPath);
    final file = File(exportPath);
    final parent = file.parent;
    if (!await parent.exists()) {
      await parent.create(recursive: true);
    }

    await file.writeAsBytes(bytes, flush: true);
    AppLogger.info('PDF print output saved at: ${file.path}');
    return true;
  }

  String _ensurePdfExtension(String path) {
    return path.toLowerCase().endsWith('.pdf') ? path : '$path.pdf';
  }
}
