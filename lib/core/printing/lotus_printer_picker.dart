import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

bool isFileDestination(Printer printer) {
  final name = printer.name.toLowerCase();
  return name.contains('pdf') ||
      name.contains('xps document writer') ||
      name.contains('onenote');
}

Future<Printer?> selectLotusPrinter(BuildContext context, String title,
    {required PdfPageFormat? format, required bool useDriver}) async {
  final info = await Printing.info();
  if (!context.mounted) return null;
  if (!info.canListPrinters) {
    return Printing.pickPrinter(context: context, title: title);
  }
  final media = format == null
      ? ''
      : '${(format.width / PdfPageFormat.mm).round()} × ${(format.height / PdfPageFormat.mm).round()} mm';
  final description = [
    if (media.isNotEmpty) media,
    useDriver ? 'Printer defaults' : 'Document size',
  ].join('  •  ');
  var printers = Printing.listPrinters();
  return showDialog<Printer>(
    context: context,
    builder: (dialog) => StatefulBuilder(
      builder: (context, update) => AlertDialog(
        title: Text(title),
        content: SizedBox(
          width: 420,
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(description,
                    style: Theme.of(context).textTheme.bodyMedium),
                const Divider(height: 24),
                Flexible(
                    child: FutureBuilder<List<Printer>>(
                  future: printers,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const LinearProgressIndicator();
                    }
                    if (snapshot.hasError) {
                      return const Text(
                          'Cannot read printers. Check the print service and refresh.');
                    }
                    final items = [...?snapshot.data]..sort(_comparePrinters);
                    if (items.isEmpty) {
                      return const Text(
                          'No printers found. Add a printer in system settings, then refresh.');
                    }
                    return ListView.builder(
                      shrinkWrap: true,
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final printer = items[index];
                        final file = isFileDestination(printer);
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          enabled: printer.isAvailable,
                          leading: Icon(file
                              ? Icons.picture_as_pdf_outlined
                              : Icons.print_outlined),
                          title: Text(printer.name),
                          subtitle: Text([
                            if (!printer.isAvailable)
                              'Offline or paused'
                            else if (file)
                              'Save a PDF file'
                            else
                              'Send to printer',
                            if (printer.isDefault) 'System default',
                          ].join('  •  ')),
                          onTap: printer.isAvailable
                              ? () => Navigator.pop(dialog, printer)
                              : null,
                        );
                      },
                    );
                  },
                )),
              ]),
        ),
        actions: [
          TextButton.icon(
              onPressed: () => update(() => printers = Printing.listPrinters()),
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh')),
          TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Cancel')),
        ],
      ),
    ),
  );
}

int _comparePrinters(Printer a, Printer b) {
  if (a.isAvailable != b.isAvailable) return a.isAvailable ? -1 : 1;
  if (a.isDefault != b.isDefault) return a.isDefault ? -1 : 1;
  return a.name.compareTo(b.name);
}
