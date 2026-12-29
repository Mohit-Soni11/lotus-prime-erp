import 'dart:io';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:lotus_erp/core/printing/issued_pdf_print.dart';
import 'package:printing/printing.dart';
import 'package:pdf/pdf.dart';
import '../../../domain/entities/metal_dispatch.dart';
import '../../exports/metal_dispatch_pdf.dart';
import 'melting_theme.dart';

Future<void> showDispatchDocuments(
    BuildContext context, MetalDispatchStore store, String batch) async {
  await showDialog<void>(
      context: context,
      builder: (ctx) => Theme(
          data: MeltingTheme.light(ctx),
          child: _Documents(store: store, batch: batch)));
}

class _Documents extends StatefulWidget {
  final MetalDispatchStore store;
  final String batch;
  const _Documents({required this.store, required this.batch});
  @override
  State<_Documents> createState() => _DocumentsState();
}

class _DocumentsState extends State<_Documents> {
  late final Future<List<MetalDispatch>> docs =
      widget.store.documents(widget.batch);
  bool busy = false;
  String? message;
  final selection = <String, DispatchOutput>{};
  DispatchOutput selected(MetalDispatch doc) =>
      selection[doc.number] ?? DispatchOutput.original;
  bool printsSet(MetalDispatch doc) =>
      doc.layoutVersion == 2 &&
      doc.details.registered &&
      (selected(doc) == DispatchOutput.original ||
          selected(doc) == DispatchOutput.triplicate);

  Widget choice(MetalDispatch doc) {
    final countLabel =
        doc.sources.length == 1 ? '1 entry' : '${doc.sources.length} entries';
    return DropdownButton<DispatchOutput>(
        isExpanded: true,
        value: selected(doc),
        style: MeltingTheme.body,
        dropdownColor: Colors.white,
        onChanged: busy
            ? null
            : (value) {
                if (value == null) return;
                setState(() {
                  selection[doc.number] = value;
                  message = null;
                });
              },
        items: [
          DropdownMenuItem(
              value: DispatchOutput.original,
              child: Text('${doc.details.title}   /   $countLabel')),
          if (doc.details.registered)
            const DropdownMenuItem(
                value: DispatchOutput.triplicate,
                child: Text('Print set   /   3 labelled copies')),
          DropdownMenuItem(
              value: DispatchOutput.sources,
              child: Text('Item list   /   $countLabel')),
          const DropdownMenuItem(
              value: DispatchOutput.tag, child: Text('Packet tag')),
        ]);
  }

  Future<void> open(MetalDispatch doc, String action) async {
    if (busy) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final output = action == 'print' && printsSet(doc)
          ? DispatchOutput.triplicate
          : selected(doc);
      // Always reopen the archived original, including legacy multi-page PDFs.
      final Uint8List bytes = output == DispatchOutput.original
          ? await widget.store.documentBytes(doc.number)
          : await MetalDispatchPdf.build(doc, output: output);
      final suffix = switch (output) {
        DispatchOutput.original => '',
        DispatchOutput.triplicate => '-print-set',
        DispatchOutput.sources => '-item-list',
        DispatchOutput.tag => '-packet-tag'
      };
      if (!mounted) return;
      final name = '${doc.number.replaceAll('/', '-')}$suffix.pdf';
      if (action == 'save') {
        final path = await FilePicker.platform.saveFile(
            dialogTitle: 'Save dispatch PDF',
            fileName: name,
            type: FileType.custom,
            allowedExtensions: const ['pdf'],
            lockParentWindow: true);
        if (path == null) return;
        final file =
            File(path.toLowerCase().endsWith('.pdf') ? path : '$path.pdf');
        await file.create(exclusive: true);
        await file.writeAsBytes(bytes, flush: true);
        message = 'Saved to ${file.path}';
      } else if (action == 'print') {
        if (!await printIssuedPdf(bytes, name: name)) {
          message = 'Print cancelled or unavailable.';
        }
      } else {
        await showDialog<void>(
            context: context,
            builder: (ctx) => Dialog(
                    child: Column(children: [
                  Row(children: [
                    const SizedBox(width: 18),
                    Expanded(
                        child: Text(doc.number, style: MeltingTheme.heading)),
                    IconButton(
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close, color: MeltingTheme.ink))
                  ]),
                  Expanded(
                      child: PdfPreview(
                          build: (_) => bytes,
                          initialPageFormat: PdfPageFormat.a4,
                          useActions: false,
                          canDebug: false,
                          allowPrinting: false,
                          allowSharing: false,
                          canChangePageFormat: false,
                          canChangeOrientation: false))
                ])));
      }
    } on PathExistsException {
      message = 'A file with this name exists. Choose a different name.';
    } catch (_) {
      message =
          'Could not complete this action. Reopen Documents to try again.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          scrollable: true,
          title: Text('Dispatch documents   /   ${widget.batch}',
              style: MeltingTheme.heading),
          content: SizedBox(
              width: 580,
              child: FutureBuilder<List<MetalDispatch>>(
                  future: docs,
                  builder: (_, snapshot) {
                    if (snapshot.hasError) {
                      return const Text(
                          'Could not load the documents. Reopen this batch.',
                          style: MeltingTheme.body);
                    }
                    if (!snapshot.hasData) {
                      return const LinearProgressIndicator();
                    }
                    final items = snapshot.data!;
                    if (items.isEmpty) {
                      return const Text(
                          'This batch predates dispatch documents. No challan was issued here.',
                          style: MeltingTheme.body);
                    }
                    return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                              'Sign the copies before travel. Carry the required transport documents separately.',
                              style: MeltingTheme.caption),
                          if (message != null)
                            SelectableText(message!, style: MeltingTheme.body),
                          for (final doc in items) ...[
                            const Divider(height: 24),
                            Text('${doc.number}    /    ${doc.details['mint']}',
                                style: MeltingTheme.body
                                    .copyWith(fontWeight: FontWeight.w900)),
                            Text(
                                '${MeltingTheme.day.format(doc.issued)}   /   ${doc.details['purpose']}   /   ${doc.details['weight']} g',
                                style: MeltingTheme.caption),
                            if (doc.details['check'].isNotEmpty)
                              Text(
                                  'E-way bill   /   ${doc.details['check']}  ${doc.details['basis']}',
                                  style: MeltingTheme.caption),
                            if (doc.layoutVersion == 2) choice(doc),
                            const SizedBox(height: 10),
                            Wrap(spacing: 8, runSpacing: 8, children: [
                              OutlinedButton(
                                  onPressed:
                                      busy ? null : () => open(doc, 'view'),
                                  child: const Text('Preview PDF')),
                              OutlinedButton(
                                  onPressed:
                                      busy ? null : () => open(doc, 'print'),
                                  child: Text(printsSet(doc)
                                      ? 'Print 3 copies'
                                      : 'Print')),
                              FilledButton(
                                  onPressed:
                                      busy ? null : () => open(doc, 'save'),
                                  child: const Text('Save PDF')),
                            ]),
                          ]
                        ]);
                  })),
          actions: [
            OutlinedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Done'))
          ]);
}
