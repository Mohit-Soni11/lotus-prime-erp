import 'dart:convert';
import 'dart:typed_data';
import 'package:intl/intl.dart';
import 'package:lotus_erp/core/pdf/lotus_pdf_theme.dart';
import 'package:lotus_erp/features/print_templates/application/standard/lotus_standard_header_primitives.dart';
import 'package:lotus_erp/features/sales_pos/application/pdf/signature/signature_style.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import '../../domain/entities/metal_dispatch.dart';

enum DispatchOutput { original, triplicate, sources, tag }

/// One original per journey. Supporting pages and labelled copies are
/// rendered on demand from the issued record, never from live inventory.
class MetalDispatchPdf {
  static const line = SignatureStyle.line;
  static const bodySize = 10.0;
  static pw.TextStyle display(double size, {double tracking = .35}) =>
      SignatureStyle.display(size, tracking: tracking, color: PdfColors.black);
  final MetalDispatch doc;
  final DispatchDetails f;
  MetalDispatchPdf._(this.doc) : f = doc.details;

  static Future<Uint8List> build(MetalDispatch doc,
      {pw.ThemeData? theme,
      DispatchOutput output = DispatchOutput.original}) async {
    final layout = MetalDispatchPdf._(doc);
    final pdf = pw.Document(
        theme: theme ?? await LotusPdfTheme.reportTheme(),
        title: '${doc.details.title} ${doc.number}',
        author: doc.details['shop'],
        creator: 'Lotus ERP');
    switch (output) {
      case DispatchOutput.original:
      case DispatchOutput.triplicate:
        final copies = doc.details.registered
            ? [
                'ORIGINAL FOR CONSIGNEE',
                if (output == DispatchOutput.triplicate) ...[
                  'DUPLICATE FOR TRANSPORTER',
                  'TRIPLICATE FOR CONSIGNOR'
                ]
              ]
            : ['MOVEMENT RECORD'];
        for (final copy in copies) {
          layout.challan(pdf, copy);
        }
      case DispatchOutput.sources:
        layout.sources(pdf);
      case DispatchOutput.tag:
        layout.tag(pdf);
    }
    return pdf.save();
  }

  String get date =>
      DateFormat('dd MMM yyyy, hh:mm a', 'en_US').format(doc.issued);
  String g(int mg) => (mg / 1000).toStringAsFixed(3);
  String get amount =>
      NumberFormat.currency(locale: 'en_IN', symbol: 'INR ', decimalDigits: 2)
          .format(f.valuePaise / 100);
  int get gross => doc.sources.fold<int>(0, (s, e) => s + e.grossMg);
  int get net => doc.sources.fold<int>(0, (s, e) => s + e.netMg);
  pw.Widget gap(double h) => pw.SizedBox(height: h);
  String get packetWeight => '${g(f.weightMg)} g';
  pw.Widget text(String s, {double size = bodySize, pw.TextAlign? align}) =>
      pw.Text(s, textAlign: align, style: SignatureStyle.ink(size));
  pw.Widget heading(String s) => pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 9),
      child: pw.Row(children: [
        SignatureStyle.star(),
        pw.SizedBox(width: 6),
        pw.Text(s, tightBounds: true, style: display(11.4, tracking: .65)),
        pw.SizedBox(width: 10),
        pw.Expanded(child: pw.Container(height: .55, color: line))
      ]));
  pw.Widget row(String k, String v, {double width = 95}) => pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.SizedBox(width: width, child: text(k)),
        pw.Expanded(child: text(v))
      ]));
  pw.Widget pair(List<pw.Widget> a, List<pw.Widget> b) =>
      pw.Row(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        for (final items in [a, b]) ...[
          if (items == b) pw.SizedBox(width: 22),
          pw.Expanded(
              child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                  children: items))
        ]
      ]);
  pw.Widget mark() {
    final circle = f['logoShape'] != 'square';
    final shape = circle ? pw.BoxShape.circle : pw.BoxShape.rectangle;
    final initials = f['shop']
        .split(RegExp(r'\s+'))
        .where((s) => s.isNotEmpty)
        .take(2)
        .map((s) => String.fromCharCode(s.runes.first))
        .join()
        .toUpperCase();
    final logo = f['logo'];
    final body = logo.isNotEmpty
        ? pw.Image(pw.MemoryImage(base64Decode(logo)), fit: pw.BoxFit.contain)
        : pw.Container(
            padding: const pw.EdgeInsets.all(3),
            decoration: pw.BoxDecoration(
                shape: shape,
                border: pw.Border.all(color: SignatureStyle.gold, width: 1)),
            child: pw.Container(
                decoration: pw.BoxDecoration(
                    shape: shape,
                    border: pw.Border.all(color: line, width: .5),
                    color: PdfColors.white),
                child: pw.Column(
                    mainAxisAlignment: pw.MainAxisAlignment.center,
                    children: [
                      SignatureStyle.star(size: 8),
                      gap(2),
                      pw.Text(initials, style: display(23), tightBounds: true),
                      gap(3),
                      SignatureStyle.star(size: 8)
                    ])));
    return pw.SizedBox(
        width: 74, height: 74, child: circle ? pw.ClipOval(child: body) : body);
  }

  pw.Widget contact(String icon, String value) => pw.Padding(
      padding: const pw.EdgeInsets.only(top: 3),
      child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.center, children: [
        pw.SizedBox(
            width: 11,
            height: 11,
            child: LotusStandardHeaderPrimitives.contactIcon(icon)),
        pw.SizedBox(width: 4),
        pw.Flexible(child: text(value, align: pw.TextAlign.center))
      ]));

  pw.Widget header(String copy) =>
      pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        pw.Row(children: [
          mark(),
          pw.SizedBox(width: 9),
          pw.Expanded(
              child: pw.Column(children: [
            pw.Text(f['shop'].toUpperCase(),
                textAlign: pw.TextAlign.center,
                tightBounds: true,
                style: display(f['shop'].length > 24 ? 17 : 21, tracking: .8)),
            gap(4),
            contact('location', f['shopAddress']),
            if (f['phone'].isNotEmpty) contact('phone', f['phone']),
            if (!f.isMovementNote)
              contact(
                  'gst',
                  f.registered
                      ? 'GSTIN  ${f['shopGst']}'
                      : 'Unregistered sender')
          ])),
          pw.SizedBox(width: 9),
          pw.SizedBox(
              width: 131,
              child: pw.Column(children: [
                pw.FittedBox(
                    fit: pw.BoxFit.scaleDown,
                    child:
                        pw.Text(f.title.toUpperCase(), style: display(12.5))),
                gap(4),
                pw.Container(height: .75, color: SignatureStyle.gold),
                gap(5),
                pw.Text(copy,
                    style: SignatureStyle.ink(9, tracking: .2),
                    textAlign: pw.TextAlign.center)
              ]))
        ]),
        gap(9),
        SignatureStyle.ornament(),
        gap(14)
      ]);

  pw.Widget footer(String copy, pw.Context ctx) =>
      pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.stretch, children: [
        gap(8),
        SignatureStyle.ornament(height: 13),
        gap(6),
        pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          text(doc.number),
          text(copy),
          text('Page ${ctx.pageNumber} of ${ctx.pagesCount}')
        ])
      ]);
  void page(pw.Document pdf, String copy, List<pw.Widget> content,
      {bool source = false}) {
    final first = pdf.document.pdfPageList.pages.length + 1;
    pdf.addPage(pw.MultiPage(
        maxPages: 500,
        pageTheme: pw.PageTheme(
            pageFormat: PdfPageFormat.a4,
            margin: SignatureStyle.pageMargin,
            buildForeground: (_) => SignatureStyle.frame()),
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        header: (ctx) => !source && ctx.pageNumber == first
            ? header(copy)
            : pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                    pw.Row(children: [
                      pw.Expanded(
                          child: pw.Text(f['shop'].toUpperCase(),
                              style: display(14))),
                      text(doc.number)
                    ]),
                    gap(5),
                    SignatureStyle.ornament(height: 10),
                    gap(7),
                    heading(source
                        ? 'METAL SOURCE STATEMENT'
                        : f.title.toUpperCase())
                  ]),
        footer: (ctx) => footer(copy, ctx),
        build: (_) => content));
  }

  pw.Widget metalTable() {
    final fields = [
      'Metal',
      if (f.isMovementNote) ...[
        'Packets',
        'Metal weight'
      ] else ...[
        'Description',
        'HSN',
        'Metal weight',
        f.registered ? 'Taxable value' : 'Declared value'
      ]
    ];
    final values = [
      doc.metal,
      if (f.isMovementNote) ...[
        '1',
        packetWeight
      ] else ...[
        f['description'],
        f['hsn'],
        packetWeight,
        amount
      ]
    ];
    return pw.Table(
        columnWidths: {
          for (final e in (f.isMovementNote
                  ? [2.0, 1.5, 2.0]
                  : [1.3, 3.0, 1.5, 2.0, 2.6])
              .asMap()
              .entries)
            e.key: pw.FlexColumnWidth(e.value)
        },
        defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
        children: [
          for (final header in [true, false])
            pw.TableRow(
                decoration: const pw.BoxDecoration(
                    border: pw.Border(bottom: SignatureStyle.hairline)),
                children: [
                  for (int i = 0; i < fields.length; i++)
                    pw.Padding(
                        padding: pw.EdgeInsets.symmetric(
                            horizontal: 5, vertical: header ? 6 : 11),
                        child: text((header ? fields : values)[i],
                            align: (f.isMovementNote ? i > 0 : i > 2)
                                ? pw.TextAlign.right
                                : pw.TextAlign.left))
                ])
        ]);
  }

  String get sourceSummary {
    final refs = doc.sources.map((e) => e.reference).toSet();
    final count = doc.sources.length;
    final entries = count == 1 ? '1 entry' : '$count entries';
    final label = refs.length == 1 ? 'document' : 'documents';
    final list =
        refs.length <= 3 ? refs.join(', ') : 'References are on the item list.';
    return '$entries, ${refs.length} $label.  $list';
  }

  pw.Widget signatures(List<String> labels) => pw.Container(
      margin: const pw.EdgeInsets.only(top: 42),
      child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            for (final s in labels)
              pw.Container(
                  width: 151,
                  padding: const pw.EdgeInsets.only(top: 6),
                  decoration: const pw.BoxDecoration(
                      border: pw.Border(top: SignatureStyle.hairline)),
                  child: text(s, align: pw.TextAlign.center))
          ]));
  void challan(pw.Document pdf, String copy) {
    final previous = doc.previous.isNotEmpty;
    page(pdf, copy, [
      pair([
        heading('MINT / JOB WORKER'),
        text(f['mint']),
        gap(4),
        text(f['address']),
        if (!f.isMovementNote) ...[
          gap(4),
          text('${DispatchDetails.state(f['toState'])}  (${f['toState']})'),
          gap(4),
          text(f['mintGst'].isEmpty
              ? 'Unregistered processor'
              : 'GSTIN  ${f['mintGst']}')
        ],
      ], [
        heading('DISPATCH DETAILS'),
        row(f.registered ? 'Challan No.' : 'Document No.', doc.number),
        row('Date & time', date),
        row('Batch No.', doc.batch),
        row('Purpose', f['purpose']),
        if (previous) row('Previous ref.', doc.previous)
      ]),
      gap(17),
      heading('PACKET CONTENTS'),
      metalTable(),
      gap(10),
      row('Source records', sourceSummary),
      gap(17),
      if (f.isMovementNote) ...[
        if (previous) row('Pickup address', f.origin),
        if (!previous && gross != net)
          row('Purchase weights', 'Gross ${g(gross)} g    /    Net ${g(net)} g')
      ] else ...[
        pair([
          heading('TRANSPORT'),
          row('Carried by', f['carrierName'], width: 80),
          row('Carrier type', f['carrier'], width: 80),
          row('Mode', f['mode'], width: 80),
          if (f['vehicle'].isNotEmpty)
            row('Vehicle / ref.', f['vehicle'], width: 80),
        ], [
          heading('PACKET & ROUTE'),
          row('From state',
              '${DispatchDetails.state(f['fromState'])} (${f['fromState']})'),
          row('Packet count', '1'),
          if (f['seal'].isNotEmpty) row('Packet / seal ID', f['seal']),
          row(
              'E-way bill',
              f['ewb'].isNotEmpty
                  ? f['ewb']
                  : f['check'] == DispatchDetails.checks[1]
                      ? 'Required before dispatch'
                      : f['check']),
          if (f.interstate) row('Place of supply', f['place']),
        ]),
        if (previous || f.origin != f['shopAddress'])
          row('Pickup address', f.origin),
        if (previous) row('Prior handover', f['report']),
      ],
      gap(17),
      pw.Container(
          child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
            heading('DECLARATION'),
            text(
                'The goods are sent for processing and return. No sale or transfer of ownership takes place.'),
            if (f['carrier'] == 'Employee') ...[
              gap(5),
              text(
                  "${f['shop']} authorises ${f['carrierName']} to deliver this packet to ${f['mint']}.")
            ],
          ])),
      pw.Spacer(),
      pw.Container(
          padding: const pw.EdgeInsets.only(top: 16, bottom: 6),
          child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.stretch,
              children: [
                heading('RECEIVER ACKNOWLEDGEMENT'),
                gap(6),
                pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      for (final label in [
                        'Date & time',
                        'Received weight (g)',
                        'Packet condition'
                      ])
                        pw.SizedBox(
                            width: 151,
                            child: pw.Column(
                                crossAxisAlignment:
                                    pw.CrossAxisAlignment.stretch,
                                children: [
                                  text(label),
                                  gap(20),
                                  pw.Container(height: .55, color: line)
                                ]))
                    ]),
                signatures([
                  'Authorised signatory',
                  if (!f.isMovementNote) 'Carrier signature',
                  'Receiver signature & stamp'
                ])
              ]))
    ]);
  }

  void sources(pw.Document pdf) {
    page(
        pdf,
        'SOURCE ENTRIES',
        [
          pair([row('Batch No.', doc.batch)], [row('Issued', date)]),
          row('Source totals',
              '${doc.sources.length} lines    /    Gross ${g(gross)} g    /    Net ${g(net)} g'),
          gap(5),
          pw.TableHelper.fromTextArray(
              border: const pw.TableBorder(
                  horizontalInside: pw.BorderSide(width: .5, color: line)),
              headerDecoration: const pw.BoxDecoration(
                  border: pw.Border(bottom: SignatureStyle.hairline)),
              headerStyle: SignatureStyle.ink(9),
              cellStyle: SignatureStyle.ink(8.5),
              headerPadding:
                  const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 3),
              cellPadding:
                  const pw.EdgeInsets.symmetric(vertical: .17, horizontal: 3),
              columnWidths: {
                for (final e
                    in [.8, 2.4, 2.6, 2.0, 3.7, 1.6, 1.6].asMap().entries)
                  e.key: pw.FlexColumnWidth(e.value)
              },
              headerAlignment: pw.Alignment.centerLeft,
              headerAlignments: {
                5: pw.Alignment.centerRight,
                6: pw.Alignment.centerRight
              },
              cellAlignments: {
                5: pw.Alignment.centerRight,
                6: pw.Alignment.centerRight
              },
              headers: [
                'No.',
                'Source',
                'Reference',
                'Date',
                'Item',
                'Gross g',
                'Net g'
              ],
              data: [
                for (final (i, e) in doc.sources.indexed)
                  [
                    '${i + 1}',
                    switch (e.source) {
                      'Exchange Adjustment' => 'Exchange',
                      'Purchase From Customer' => 'Sales purchase',
                      'Booking Advance Metal' => 'Booking metal',
                      _ => e.source
                    },
                    e.reference,
                    DateFormat('dd MMM yyyy', 'en_US').format(e.date),
                    e.description,
                    g(e.grossMg),
                    g(e.netMg)
                  ]
              ]),
        ],
        source: true);
  }

  void tag(pw.Document pdf) {
    pdf.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: SignatureStyle.pageMargin,
        build: (_) => pw.Container(
            width: 248,
            padding: const pw.EdgeInsets.all(14),
            decoration: pw.BoxDecoration(
                border: pw.Border.all(color: SignatureStyle.gold, width: .7)),
            child: pw.Column(
                mainAxisSize: pw.MainAxisSize.min,
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                children: [
                  heading('PACKET   /   01 OF 01'),
                  text(doc.number, size: 13),
                  gap(6),
                  text('Batch   ${doc.batch}'),
                  gap(4),
                  text(date),
                  gap(4),
                  text('Metal weight   $packetWeight'),
                  if (f['seal'].isNotEmpty) ...[
                    gap(4),
                    text('Seal   ${f['seal']}')
                  ]
                ]))));
  }
}
