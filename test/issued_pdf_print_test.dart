import 'package:file_picker/file_picker.dart';
import 'package:lotus_erp/core/printing/issued_pdf_print.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/printing/lotus_pdf_print_dispatcher.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';
import 'package:pdf/widgets.dart' as pw;

class _CancelledSave extends FilePicker {
  String? suggestedName;

  @override
  Future<String?> saveFile({
    String? dialogTitle,
    String? fileName,
    String? initialDirectory,
    FileType type = FileType.any,
    List<String>? allowedExtensions,
    Uint8List? bytes,
    bool lockParentWindow = false,
  }) async {
    suggestedName = fileName;
    return null;
  }
}

void main() {
  test('issued size preserves landscape, A5 and booking roll dimensions',
      () async {
    for (final format in [
      PdfPageFormat.a4.landscape,
      PdfPageFormat.a5,
      const PdfPageFormat(80 * PdfPageFormat.mm, 900 * PdfPageFormat.mm)
    ]) {
      final doc = pw.Document()
        ..addPage(pw.Page(pageFormat: format, build: (_) => pw.Text('Test')));
      final actual = issuedPageFormat(await doc.save())!;
      expect(actual.width, closeTo(format.width, 0.01));
      expect(actual.height, closeTo(format.height, 0.01));
    }
    expect(issuedPageFormat(Uint8List(0)), isNull);
  });

  testWidgets('thermal app handoff to a simulated printer driver',
      (tester) async {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('net.nfet.printing');
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final requests = <Map<dynamic, dynamic>>[];
    final save = _CancelledSave();
    FilePicker.platform = save;
    messenger.setMockMethodCallHandler(channel, (call) async {
      switch (call.method) {
        case 'printingInfo':
          return {
            'canPrint': true,
            'canListPrinters': true,
            'directPrint': true
          };
        case 'listPrinters':
          return [
            {
              'name': 'Microsoft Print to PDF',
              'url': 'fake:pdf',
              'available': true
            },
            {
              'name': 'Paused printer',
              'url': 'fake:offline',
              'available': false
            },
            {
              'name': 'Simulated device',
              'url': 'fake:driver',
              'default': true,
              'available': true
            }
          ];
        case 'printPdf':
          requests.add(call.arguments as Map);
          if (requests.length == 1) {
            throw PlatformException(
                code: 'OFFLINE', message: 'Simulated printer failure');
          }
          await messenger.handlePlatformMessage(
            channel.name,
            channel.codec.encodeMethodCall(MethodCall('onCompleted', {
              'job': requests.last['job'],
              'completed': true,
            })),
            null,
          );
          return 1;
        default:
          throw StateError(call.method);
      }
    });
    final docs = <int, Uint8List>{};
    await tester.runAsync(() async {
      for (final mm in [57, 80]) {
        final doc = pw.Document()
          ..addPage(pw.Page(
              pageFormat:
                  PdfPageFormat(mm * PdfPageFormat.mm, 250 * PdfPageFormat.mm),
              build: (_) => pw.Text('Test')));
        docs[mm] = await doc.save();
      }
    });
    await tester
        .pumpWidget(const MaterialApp(home: Scaffold(body: Text('Sim'))));
    for (final mm in [57, 80]) {
      final job = const LotusPdfPrintDispatcher().dispatch(
          context: tester.element(find.text('Sim')),
          bytes: docs[mm]!,
          documentName: 'Check',
          outputFileName: 'Check.pdf',
          printerPickerTitle: 'Select',
          virtualSaveDialogTitle: 'Save',
          colorMode: mm == 80
              ? LotusPrintColorMode.blackAndWhite
              : LotusPrintColorMode.color,
          usePrinterSettings: false);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Simulated device'));
      await tester.pumpAndSettle();
      expect(await job,
          mm == 57 ? LotusPdfPrintResult.failed : LotusPdfPrintResult.printed);
      final request = requests.last;
      expect(request['width'] / PdfPageFormat.mm, closeTo(mm, 0.01));
      expect(request['height'] / PdfPageFormat.mm, closeTo(250, 0.01));
      expect(request['usePrinterSettings'], isFalse);
      expect(request['outputType'],
          mm == 80 ? OutputType.grayscale.index : OutputType.generic.index);
    }
    Future<LotusPdfPrintResult> pick() =>
        const LotusPdfPrintDispatcher().dispatch(
            context: tester.element(find.text('Sim')),
            bytes: docs[57]!,
            documentName: 'Check',
            outputFileName: 'Check.pdf',
            printerPickerTitle: 'Select',
            virtualSaveDialogTitle: 'Save');
    final pdf = pick();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Microsoft Print to PDF'));
    await tester.pumpAndSettle();
    expect(await pdf, LotusPdfPrintResult.cancelled);
    expect(save.suggestedName, 'Check.pdf');

    final cancel = pick();
    await tester.pumpAndSettle();
    expect(find.text('Offline or paused'), findsOneWidget);
    await tester.tap(find.text('Paused printer'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await cancel, LotusPdfPrintResult.cancelled);
    expect(requests, hasLength(2));
  });
}
