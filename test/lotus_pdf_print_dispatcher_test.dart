import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/printing/lotus_pdf_print_dispatcher.dart';
import 'package:printing/printing.dart';

void main() {
  group('LotusPdfPrintDispatcher', () {
    const dispatcher = LotusPdfPrintDispatcher();

    test('detects common virtual PDF printers', () {
      expect(
        dispatcher.isVirtualPdfPrinter(
          const Printer(
            url: 'winspool://Microsoft Print to PDF',
            name: 'Microsoft Print to PDF',
          ),
        ),
        isTrue,
      );
      expect(
        dispatcher.isVirtualPdfPrinter(
          const Printer(
            url: 'winspool://xps',
            name: 'Microsoft XPS Document Writer',
          ),
        ),
        isTrue,
      );
      expect(
        dispatcher.isVirtualPdfPrinter(
          const Printer(
            url: 'winspool://note',
            name: 'Send To OneNote',
          ),
        ),
        isTrue,
      );
    });

    test('keeps physical printers on direct print path', () {
      expect(
        dispatcher.isVirtualPdfPrinter(
          const Printer(
            url: 'ipp://192.168.1.20/printers/hp-laserjet',
            name: 'HP LaserJet Pro',
            model: 'LaserJet XPS driver',
            comment: 'Supports PDF direct print',
          ),
        ),
        isFalse,
      );
    });

    test('marks only completed print results as completed', () {
      expect(LotusPdfPrintResult.printed.completed, isTrue);
      expect(LotusPdfPrintResult.savedVirtualOutput.completed, isTrue);
      expect(LotusPdfPrintResult.cancelled.completed, isFalse);
      expect(LotusPdfPrintResult.failed.completed, isFalse);
    });

    test('maps print colour modes to printer output intents', () {
      expect(LotusPrintColorMode.color.label, 'Colour');
      expect(LotusPrintColorMode.color.outputType, OutputType.generic);
      expect(LotusPrintColorMode.blackAndWhite.label, 'Black & White');
      expect(
        LotusPrintColorMode.blackAndWhite.outputType,
        OutputType.grayscale,
      );
    });
  });
}
