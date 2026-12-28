import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lotus_erp/core/printing/standard_signature_image.dart';
import 'package:lotus_erp/features/print_templates/application/preview/print_template_preview_fixtures.dart';
import 'package:lotus_erp/features/print_templates/domain/print_template_registry.dart';
import 'package:lotus_erp/features/sales_pos/application/pdf/pos_invoice_pdf_builder.dart';
import 'package:lotus_erp/features/sales_pos/application/pdf/pos_lotus_classic_invoice_pdf_layout.dart';
import 'package:lotus_erp/features/sales_pos/application/pdf/pos_lotus_economy_invoice_pdf_layout.dart';
import 'package:lotus_erp/features/sales_pos/application/pdf/pos_lotus_signature_invoice_pdf_layout.dart';
import 'package:lotus_erp/features/sales_pos/application/pdf/standard/pos_lotus_standard_invoice_pdf_layout.dart';
import 'package:lotus_erp/features/sales_pos/application/services/pos_invoice_scope_service.dart';
import 'package:lotus_erp/features/settings/billing_setup/shop_info/domain/shop_print_information.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_models/sales_pos_models.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:lotus_erp/features/sales_pos/application/pdf/pos_invoice_print_config.dart';
import 'package:lotus_erp/core/pdf/lotus_pdf_theme.dart';

// Read the text before font subsetting, independent of the host's installed fonts.
Iterable<pw.Widget> _walk(pw.Widget node) sync* {
  yield node;
  if (node is pw.MultiChildWidget) {
    for (final child in node.children) {
      yield* _walk(child);
    }
  } else if (node is pw.SingleChildWidget && node.child != null) {
    yield* _walk(node.child!);
  } else if (node is pw.SizedBox && node.child != null) {
    yield* _walk(node.child!);
  } else if (node is pw.Container && node.child != null) {
    yield* _walk(node.child!);
  }
}

Iterable<pw.RichText> _text(pw.Widget node) =>
    _walk(node).whereType<pw.RichText>();

List<pw.Widget> _classicSections(PosInvoiceModel invoice,
    {bool suppressPaymentSettlement = false}) {
  final layout = PosLotusClassicInvoicePdfLayout(
    suppressPaymentSettlement: suppressPaymentSettlement,
    scopeService: const PosInvoiceScopeService(),
    metalPrintSettings: PrintTemplatePreviewFixtures.salesPrintSettings,
  );
  final page = layout.build(invoice, includePolicyBlock: false) as pw.Column;
  return page.children;
}

pw.Widget _classicHeader(PosInvoiceModel invoice) =>
    _classicSections(invoice).first;

List<pw.Widget> _standardSections(PosInvoiceModel invoice,
        {bool suppressPaymentSettlement = false}) =>
    PosLotusStandardInvoicePdfLayout(
      suppressPaymentSettlement: suppressPaymentSettlement,
      scopeService: const PosInvoiceScopeService(),
      metalPrintSettings: PrintTemplatePreviewFixtures.salesPrintSettings,
    ).buildSections(invoice);

Iterable<pw.RichText> _classicText(PosInvoiceModel invoice) =>
    _text(_classicHeader(invoice));

List<String> _header(PosInvoiceModel invoice) =>
    _classicText(invoice).map((node) => node.text.toPlainText()).toList();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late PosInvoiceModel sample;
  setUp(() {
    sample = PrintTemplatePreviewFixtures.salesInvoice(
            ShopPrintDocumentProfile.empty)
        .copyWith(
      shopStateCode: '20',
      customerStateCode: '10',
      invoiceNumber: 'INV-2026/27-001',
      shopPrintProfileApplied: true,
      shopPrintFields: const [
        ShopPrintDocumentField(
            id: 'shop_name',
            label: 'Name',
            value: 'Example Jewellers',
            group: ShopPrintFieldGroup.identity),
        ShopPrintDocumentField(
            id: 'business_address',
            label: 'Address',
            value: 'Market Road, Patna, India',
            group: ShopPrintFieldGroup.address),
        ShopPrintDocumentField(
            id: 'mobile_number',
            label: 'Phone',
            value: '9000000002',
            group: ShopPrintFieldGroup.contact),
        ShopPrintDocumentField(
            id: 'owner_mobile',
            label: 'Owner',
            value: '+91 90000 00000',
            group: ShopPrintFieldGroup.contact),
        ShopPrintDocumentField(
            id: 'help_desk_number',
            label: 'Help desk',
            value: '9000000001',
            group: ShopPrintFieldGroup.contact),
        ShopPrintDocumentField(
            id: 'business_email',
            label: 'Email',
            value: 'shop@example.test',
            group: ShopPrintFieldGroup.contact),
        ShopPrintDocumentField(
            id: 'gstin',
            label: 'GSTIN',
            value: 'DEMO-TAX',
            group: ShopPrintFieldGroup.statutory),
        ShopPrintDocumentField(
            id: 'bis_license',
            label: 'BIS',
            value: 'Gold: DEMO-BIS',
            group: ShopPrintFieldGroup.statutory),
      ],
    );
  });
  tearDown(() {
    for (final item in sample.saleItems) {
      item.dispose();
    }
  });
  test(
      'Signature uses the shop identity, with the reference only in invoice details',
      () {
    final layout = PosLotusSignatureInvoicePdfLayout(
      scopeService: const PosInvoiceScopeService(),
      metalPrintSettings: PrintTemplatePreviewFixtures.salesPrintSettings,
    );
    for (final due in [false, true]) {
      final bill = sample.copyWith(
        billType: due ? BillType.gst : BillType.normal,
        cashPaid: sample.grandTotal - (due ? 5000 : 0),
        balanceDue: due ? 5000 : 0,
        promiseDate: DateTime(2027, 1, 5),
        shopLogoPath: 'missing-logo.png',
      );
      final parts = layout.buildSections(bill);
      final header =
          _text(parts.first).map((node) => node.text.toPlainText()).toList();
      expect(
          header,
          containsAll([
            'EXAMPLE JEWELLERS',
            '9000000000, 9000000001',
            'shop@example.test',
            due ? 'TAX INVOICE' : 'SALES INVOICE',
            'CUSTOMER COPY'
          ]));
      expect(header, isNot(contains('JEWELLERS')));
      expect(header, isNot(contains(bill.invoiceNumber)));
      expect(header.where((line) => line == 'GSTIN: DEMO-TAX'),
          hasLength(due ? 1 : 0));
      final printed = layout.buildSections(bill, groupSettlement: true);
      expect(printed.whereType<pw.Spacer>(), isEmpty);
      final details = _text(parts[2]).toList();
      final lines = details.map((node) => node.text.toPlainText());
      expect(
          lines,
          _text(_classicSections(bill)[2])
              .map((node) => node.text.toPlainText()));
      expect(
          lines,
          containsAllInOrder(
              ['Customer', bill.customerName, 'Mobile', bill.customerMobile]));
      expect(
          lines,
          containsAll(
              ['CUSTOMER DETAILS', 'INVOICE DETAILS', bill.invoiceNumber]));
      expect(lines.where((line) => line == 'Payment Due By'),
          hasLength(due ? 1 : 0));
      final status = details.singleWhere(
          (node) => node.text.toPlainText() == (due ? 'DUE' : 'PAID'));
      expect(status.text.style?.color,
          PdfColor.fromInt(due ? 0xFFB91C1C : 0xFF166534));
    }
  });

  test('Signature keeps totals below items and anchors only the closing on A4',
      () async {
    final layout = PosLotusSignatureInvoicePdfLayout(
      scopeService: const PosInvoiceScopeService(),
      metalPrintSettings: PrintTemplatePreviewFixtures.salesPrintSettings,
    );
    double? headingTop;
    double? previousSpace;
    for (final count in [1, 3]) {
      final bill = sample.copyWith(
          saleItems: List.filled(count, sample.saleItems.first));
      final doc = pw.Document(theme: await LotusPdfTheme.reportTheme());
      final parts = layout.buildSections(bill, groupSettlement: true);
      doc.addPage(pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.fromLTRB(38, 40, 38, 36),
          build: (_) => parts));
      await doc.save();
      expect(doc.document.pdfPageList.pages, hasLength(1));
      final table = parts.whereType<pw.Table>().single;
      expect(table.children, hasLength(count + 1));
      final bottom = parts.whereType<pw.Flexible>().single;
      expect(bottom, same(parts.last));
      expect(bottom.box!.bottom, closeTo(36, .05));
      expect(bottom.box!.top, closeTo(table.box!.bottom, .05));
      // No filler table or painted rules between the last item and settlement.
      expect(parts[parts.indexOf(table) + 1], same(bottom));
      final section = (bottom.child! as pw.Inseparable).child! as pw.Column;
      final totals = section.children.first.box!;
      final closing = section.children.last.box!;
      expect(totals.top, closeTo(bottom.box!.height, .05));
      expect(closing.bottom, closeTo(0, .05));
      expect(_text(section.children.first).map((t) => t.text.toPlainText()),
          contains('Authorised Signatory'));
      expect(_text(section.children.last).map((t) => t.text.toPlainText()),
          contains('Your Trust. Our Commitment.'));
      final space = totals.bottom - closing.top;
      expect(space, greaterThan(0));
      if (previousSpace != null) expect(space, lessThan(previousSpace));
      previousSpace = space;
      // Multi-item headings include an additional section total.
      final heading = parts.whereType<pw.Row>().last;
      headingTop ??= heading.box!.top;
      expect(heading.box!.top, closeTo(headingTop, .05));
      expect(heading.box!.bottom - table.box!.top, closeTo(7, .05));
    }
  });

  test('Economy uses Classic shop and invoice fields for paid and due bills',
      () {
    final layout = PosLotusEconomyInvoicePdfLayout(
      scopeService: const PosInvoiceScopeService(),
      metalPrintSettings: PrintTemplatePreviewFixtures.salesPrintSettings,
    );
    List<String> labels(pw.Widget w) =>
        _text(w).map((node) => node.text.toPlainText()).toList();
    for (final bill in [
      sample,
      sample.copyWith(
          billType: BillType.gst,
          cashPaid: sample.grandTotal - 5000,
          balanceDue: 5000,
          promiseDate: DateTime(2027, 1, 5)),
    ]) {
      final economy = layout.buildSections(bill, includePolicyBlock: false);
      final classic = _classicSections(bill);
      expect(labels(economy.first), labels(classic.first));
      expect(labels(economy.first), isNot(contains(bill.invoiceNumber)));
      expect(labels(economy[2]), labels(classic[2]));
      final due = bill.balanceDue > 0;
      final status = _text(economy[2])
          .singleWhere((n) => n.text.toPlainText() == (due ? 'DUE' : 'PAID'));
      expect(status.text.style?.color,
          PdfColor.fromInt(due ? 0xFFB91C1C : 0xFF166534));
    }
  });

  test(
      'All A4 designs preserve metal headings, repeating columns and item values',
      () {
    sample.saleItems.first
      ..setHuidText('AB12CD')
      ..pcsCtrl.text = '2';
    final silver = SaleItemModel(metal: MetalType.silver)
      ..descCtrl.text = 'Silver chain'
      ..purityCtrl.text = '925'
      ..grossCtrl.text = '22.125'
      ..rateCtrl.text = '150';
    addTearDown(silver.dispose);
    final invoice = sample.copyWith(saleItems: [...sample.saleItems, silver]);
    final classic = _classicSections(invoice);
    final standard = _standardSections(invoice);
    final headings =
        classic.expand(_text).map((node) => node.text.toPlainText());
    expect(
        headings,
        containsAllInOrder(
            ['GOLD JEWELLERY DETAILS', 'SILVER JEWELLERY DETAILS']));
    expect(headings, isNot(contains('ITEM DETAILS')));
    final economy = PosLotusEconomyInvoicePdfLayout(
      scopeService: const PosInvoiceScopeService(),
      metalPrintSettings: PrintTemplatePreviewFixtures.salesPrintSettings,
    ).buildSections(invoice, includePolicyBlock: false);
    final signature = PosLotusSignatureInvoicePdfLayout(
      scopeService: const PosInvoiceScopeService(),
      metalPrintSettings: PrintTemplatePreviewFixtures.salesPrintSettings,
    ).buildSections(invoice);
    final signatureTables = signature.whereType<pw.Table>().toList();
    expect(signatureTables, hasLength(2));
    final tables = classic.whereType<pw.Table>().toList();
    final economyTables = economy.whereType<pw.Table>().toList();
    expect(economyTables, hasLength(tables.length));
    expect(tables, hasLength(2));
    List<String> cells(pw.TableRow row) =>
        row.children.expand(_text).map((w) => w.text.toPlainText()).toList();
    for (var i = 0; i < tables.length; i++) {
      final rows = tables[i].children;
      expect(rows.first.repeat, isTrue);
      expect(signatureTables[i].children.first.repeat, isTrue);
      expect(signatureTables[i].children.map(cells), rows.map(cells));
      expect(economyTables[i].children.first.repeat, isTrue);
      expect(economyTables[i].children.map(cells), rows.map(cells));
      expect(rows.map(cells),
          standard.whereType<pw.Table>().elementAt(i).children.map(cells));
      expect(cells(rows.first), [
        'S.No.',
        'Item Description',
        'Purity',
        'Qty',
        'Gross Wt.',
        'Less Wt.',
        'Net Wt.',
        'Rate',
        'Making',
        'Amount'
      ]);
      expect(cells(rows.last).first, '1');
    }
    expect(cells(tables.first.children.last),
        containsAll(['Gold Ring\nHUID: AB12CD', '2 PCS', '5 g']));
    expect(cells(tables.last.children.last),
        containsAll(['Silver chain', '22.125 g']));
  });

  test(
      'Classic and Economy use the Jewellery Details serial column for settlement',
      () {
    final trades = [TradeInItemModel(), TradeInItemModel()];
    for (final trade in trades) {
      addTearDown(trade.dispose);
    }
    final invoice = sample.copyWith(tradeInItems: trades);
    for (final enabled in [true, false]) {
      final settings = {
        MetalType.gold: BillSettings(showExchangeBreakdown: enabled)
      };
      for (final layout in [
        PosLotusClassicInvoicePdfLayout(
            scopeService: const PosInvoiceScopeService(),
            metalPrintSettings: settings),
        PosLotusEconomyInvoicePdfLayout(
            scopeService: const PosInvoiceScopeService(),
            metalPrintSettings: settings),
      ]) {
        final tables = layout
            .buildSections(invoice, includePolicyBlock: false)
            .whereType<pw.Table>()
            .toList();
        expect(tables, hasLength(enabled ? 2 : 1));
        if (!enabled) continue;
        final sale = tables.first;
        final settlement = tables.last;
        final serial = _text(sale.children.first.children.first).single.text;
        expect(serial.toPlainText(), 'S.No.');
        expect(settlement.children.first.repeat, isTrue);
        expect(settlement.columnWidths![0], sale.columnWidths![0]);
        expect(
            _text(settlement.children.first.children.first)
                .single
                .text
                .style
                ?.fontSize,
            serial.style?.fontSize);
        expect(
            settlement.children.map(
                (row) => _text(row.children.first).single.text.toPlainText()),
            [serial.toPlainText(), '1', '2']);
      }
    }
  });

  test(
      'Classic uses a continuous grid, centred column labels and right-aligned amounts',
      () {
    final classic = _classicSections(sample).whereType<pw.Table>().first;
    final standard = _standardSections(sample).whereType<pw.Table>().first;
    final grid = classic.border!;
    expect(grid.top.width, greaterThanOrEqualTo(.7));
    for (final edge in [grid.bottom, grid.left, grid.right]) {
      expect(edge.width, grid.top.width);
      expect(edge.color, grid.top.color);
    }
    expect(grid.verticalInside.width, greaterThanOrEqualTo(.5));
    expect(grid.horizontalInside.width, grid.verticalInside.width);
    expect(grid.horizontalInside.color, grid.top.color);
    expect(grid.verticalInside.color, grid.top.color);
    final heading = classic.children.first;
    expect(heading.decoration?.border, isNull);
    expect(
        _walk(heading.children.last).whereType<pw.FittedBox>().single.alignment,
        pw.Alignment.center);
    expect(standard.children.first.decoration?.color, PdfColors.grey200);
    final item = classic.children[1].children;
    expect(_walk(item.last).whereType<pw.FittedBox>().single.alignment,
        pw.Alignment.centerRight);
  });

  test('Classic item titles, headings, values and HUID print in bold black',
      () {
    sample.saleItems.first.setHuidText('AB12CD');
    final sections = _classicSections(sample);
    final title = sections.expand(_text).singleWhere(
        (node) => node.text.toPlainText() == 'GOLD JEWELLERY DETAILS');
    final table = sections.whereType<pw.Table>().first;
    final cells = table.children.expand((row) => row.children).expand(_text);
    for (final node in [title, ...cells]) {
      final span = node.text as pw.TextSpan;
      for (final part in [span, ...?span.children]) {
        expect(part.style?.fontWeight, pw.FontWeight.bold);
        expect(part.style?.color, PdfColors.black);
      }
    }
  });

  test(
      'Classic matches Standard header typography while retaining its own fields',
      () {
    final invoice = sample.copyWith(
      billType: BillType.gst,
      invoiceDate: DateTime(2026, 12, 27),
    );
    final sections = _standardSections(invoice);
    final standard = {
      for (final text in _text(sections.first))
        text.text.toPlainText(): text.text.style!,
    };
    final classic = {
      for (final node in _classicText(invoice))
        node.text.toPlainText(): node.text.style!,
    };
    for (final key in const [
      'Market Road, Patna',
      '9000000000, 9000000001',
      'shop@example.test',
      'GSTIN: DEMO-TAX',
      'BIS: DEMO-BIS',
      'TAX INVOICE',
      'CUSTOMER COPY',
    ]) {
      final actual = classic[key]!;
      final expected = standard[key]!;
      expect((
        actual.font,
        actual.fontSize,
        actual.fontWeight,
        actual.color,
        actual.letterSpacing
      ), (
        expected.font,
        expected.fontSize,
        expected.fontWeight,
        expected.color,
        expected.letterSpacing
      ), reason: key);
    }
    expect(classic['Example Jewellers']!.fontSize, 23);
    expect(
        _walk(_classicHeader(invoice)).whereType<pw.SvgImage>(), hasLength(5));
  });

  test(
      'Classic anchors the copy label and title at the top for every bill type',
      () {
    for (final type in [BillType.normal, BillType.gst]) {
      final header = _classicHeader(sample.copyWith(
          billType: type,
          gstPricingMode: GstPricingMode.inclusive)) as pw.Column;
      expect((header.children.first as pw.Row).crossAxisAlignment,
          pw.CrossAxisAlignment.start);
      final lines = _text(header).map((text) => text.text.toPlainText());
      expect(
          lines,
          containsAll([
            type == BillType.gst ? 'TAX INVOICE' : 'SALES INVOICE',
            'CUSTOMER COPY'
          ]));
    }
  });

  test('Classic shows all five shop details and a single tax heading', () {
    final lines = _header(sample.copyWith(
        billType: BillType.gst, gstPricingMode: GstPricingMode.inclusive));
    expect(
        lines,
        containsAll([
          'Example Jewellers',
          'Market Road, Patna',
          '9000000000, 9000000001',
          'shop@example.test',
          'GSTIN: DEMO-TAX',
          'BIS: DEMO-BIS',
          'GST INCLUDED'
        ]));
    expect(lines.where((line) => line.contains('INVOICE')), ['TAX INVOICE']);
    expect(lines[lines.indexOf('TAX INVOICE') + 1], 'CUSTOMER COPY');
    expect(lines.join(), isNot(contains('9000000002')));
    expect(lines.join(), isNot(contains(sample.invoiceNumber)));
    expect(lines, isNot(contains('MODULE')));
  });
  test(
      'Classic matches Standard details and prints number and date only below the header',
      () {
    final invoice = sample.copyWith(
      billType: BillType.gst,
      invoiceDate: DateTime(2026, 12, 27),
      customerName: 'Demo Customer',
      customerMobile: '9000000004',
      customerCity: 'Patna, Bihar, India',
      customerPan: 'TEST-PAN',
      customerAadhaar: 'XXXX XXXX 1234',
      customerGstin: 'TEST-GSTIN',
      placeOfSupply: 'Bihar',
    );
    final classic = _classicSections(invoice);
    final header =
        _text(classic.first).map((node) => node.text.toPlainText()).join();
    final details =
        _text(classic[2]).map((node) => node.text.toPlainText()).toList();
    for (final value in [invoice.invoiceNumber, '27 Dec 2026']) {
      expect(header, isNot(contains(value)));
      expect(details.where((line) => line == value), hasLength(1));
    }
    expect(
        details,
        containsAllInOrder([
          'CUSTOMER DETAILS',
          'Customer',
          'Demo Customer',
          'Mobile',
          '9000000004',
          'Address',
          'Patna\nBihar',
          'PAN',
          'TEST-PAN',
          'Aadhaar',
          'XXXX XXXX 1234',
          'GSTIN',
          'TEST-GSTIN',
          'INVOICE DETAILS',
          'Invoice No.',
          invoice.invoiceNumber,
          'Invoice Date',
          '27 Dec 2026',
          'Payment Status',
          'Place of Supply',
          'Bihar',
        ]));
    Iterable<Record> printedText(pw.Widget section) =>
        _text(section).map((node) {
          final style = node.text.style!;
          return (
            node.text.toPlainText(),
            node.textAlign,
            style.font,
            style.fontSize,
            style.fontWeight,
            style.fontStyle,
            style.color,
            style.letterSpacing,
            style.lineSpacing
          );
        });
    for (final bill in [invoice, sample]) {
      final standardSection = _standardSections(bill)[2];
      final classicSection = _classicSections(bill)[2];
      expect(_walk(classicSection).map((w) => w.runtimeType),
          _walk(standardSection).map((w) => w.runtimeType));
      expect(printedText(classicSection), printedText(standardSection));
    }
  });

  test(
      'Classic omits missing IDs, non-GST fields and suppressed settlement status',
      () {
    final walkIn = sample.copyWith(
        billType: BillType.normal,
        customerName: '',
        customerMobile: '',
        customerCity: '',
        customerPan: '',
        customerAadhaar: '',
        customerGstin: 'PRIVATE',
        placeOfSupply: 'PRIVATE');
    final details =
        _text(_classicSections(walkIn, suppressPaymentSettlement: true)[2])
            .map((node) => node.text.toPlainText());
    expect(details,
        containsAll(['Walk-in Customer', 'Invoice No.', 'Invoice Date']));
    for (final field in [
      'Mobile',
      'Address',
      'PAN',
      'Aadhaar',
      'GSTIN',
      'Place of Supply',
      'PRIVATE',
      'Payment Status'
    ]) {
      expect(details, isNot(contains(field)));
    }
  });

  for (final template
      in {'Classic': _classicSections, 'Standard': _standardSections}.entries) {
    test('${template.key} prints DUE and one promised date in red', () {
      final bill = sample.copyWith(
        billType: BillType.gst,
        placeOfSupply: 'Bihar',
        customerCity: 'Main Road, Patna, Bihar, 800001, India',
        cashPaid: sample.grandTotal - 5000,
        balanceDue: 5000,
        promiseDate: DateTime(2027, 1, 5),
      );
      final sections = template.value(bill);
      final fields = _text(sections[2]).toList();
      final lines = fields.map((node) => node.text.toPlainText()).toList();
      expect(lines, contains('Main Road, Patna\nBihar 800001'));
      final requested = _text(
              template.value(bill.copyWith(recipientDetailsRequested: true))[2])
          .map((node) => node.text.toPlainText())
          .toList();
      expect(requested, contains('Main Road, Patna\nBihar (10) 800001'));
      expect(requested, isNot(contains('State / Code')));
      final status = lines.indexOf('Payment Status');
      expect(lines.skip(status).take(5), [
        'Payment Status',
        'DUE',
        'Payment Due By',
        '05 Jan 2027',
        'Place of Supply'
      ]);
      for (final index in [status + 1, status + 3]) {
        expect(fields[index].text.style!.color,
            const PdfColor.fromInt(0xFFB91C1C));
      }
      expect(
          sections
              .expand(_text)
              .where((w) => w.text.toPlainText() == '05 Jan 2027'),
          hasLength(1));
      final suppressed = template.value(bill, suppressPaymentSettlement: true);
      final hidden = _text(suppressed[2]).map((w) => w.text.toPlainText());
      expect(hidden, isNot(contains('Payment Status')));
      expect(hidden, isNot(contains('Payment Due By')));
    });

    test('${template.key} hides promises on settled or undated invoices', () {
      final paid = sample.copyWith(promiseDate: DateTime(2027, 1, 5));
      final due = sample.copyWith(
          cashPaid: 0, balanceDue: sample.grandTotal, promiseDate: null);
      for (final invoice in [paid, due]) {
        final fields = _text(template.value(invoice)[2]).toList();
        final lines = fields.map((node) => node.text.toPlainText()).toList();
        expect(lines, isNot(contains('Payment Due By')));
        expect(lines, isNot(contains('05 Jan 2027')));
        final status = lines.indexOf('Payment Status') + 1;
        expect(lines[status], invoice == paid ? 'PAID' : 'DUE');
        expect(
            fields[status].text.style!.color,
            invoice == paid
                ? const PdfColor.fromInt(0xFF166534)
                : const PdfColor.fromInt(0xFFB91C1C));
      }
    });
  }

  test('non-GST Classic keeps BIS and omits GSTIN and disabled fields', () {
    final lines = _header(sample);
    expect(lines, containsAll(['SALES INVOICE', 'BIS: DEMO-BIS']));
    expect(lines[lines.indexOf('SALES INVOICE') + 1], 'CUSTOMER COPY');
    expect(lines.join(), isNot(contains('GSTIN')));
    final hidden = _header(sample.copyWith(
        shopPrintFields: const [],
        shopAddress: 'Private address',
        shopPhone: 'Private phone'));
    expect(hidden.join(), isNot(contains('Private')));
  });
  test(
      'Classic deduplicates normalized numbers and preserves older shop contacts',
      () {
    final duplicate = sample.copyWith(shopPrintFields: [
      ...sample.shopPrintFields.where((field) => field.id == 'owner_mobile'),
      const ShopPrintDocumentField(
          id: 'help_desk_number',
          label: 'Support',
          value: '9000000000',
          group: ShopPrintFieldGroup.contact),
    ]);
    expect(_header(duplicate), contains('9000000000'));
    expect(_walk(_classicHeader(duplicate)).whereType<pw.SvgImage>(),
        hasLength(1));
    final older = sample.copyWith(
        shopPrintFields: sample.shopPrintFields
            .where((field) => field.id == 'mobile_number')
            .toList());
    expect(_header(older), contains('9000000002'));
  });
  pw.Table statement(PosInvoiceModel invoice, {bool hidden = false}) {
    final section = _classicSections(invoice, suppressPaymentSettlement: hidden)
        .whereType<pw.Inseparable>()
        .singleWhere((section) => section.child is pw.Table);
    expect(section.canSpan, isFalse);
    return section.child! as pw.Table;
  }

  List<String> labels(pw.Table table) => [
        for (final row in table.children)
          for (final cell in row.children)
            for (final node in _text(cell)) node.text.toPlainText(),
      ];

  test('paid totals use green without changing the bill total', () {
    for (final nodes in [
      _text(statement(sample).children.last.children.first).toList(),
      _standardSections(sample).expand(_text).toList(),
    ]) {
      final index = nodes.indexWhere(
          (n) => n.text.toPlainText().toUpperCase() == 'TOTAL PAYMENT APPLIED');
      expect(index, greaterThanOrEqualTo(0));
      for (final n in [nodes[index], nodes[index + 1]]) {
        expect(n.text.style?.color, const PdfColor.fromInt(0xFF166534));
      }
    }
    for (final n in _text(statement(sample).children.last.children.last)) {
      expect(n.text.style?.color, PdfColors.black);
    }
  });

  test('All A4 templates print the net amount in words and the saved signature',
      () async {
    final dir = await Directory.systemTemp.createTemp('invoice-signature-');
    addTearDown(() => dir.delete(recursive: true));
    final source = img.Image(width: 80, height: 40, numChannels: 4);
    for (var x = 20; x < 60; x++) {
      source.setPixelRgba(x, 20, 130, 130, 130, 170);
    }
    final file =
        await File('${dir.path}/sign.png').writeAsBytes(img.encodePng(source));
    final image = StandardSignatureImage.load(file.uri.toString())!;
    final decoded = img.decodePng(image.bytes)!;
    expect(decoded.width, 44);
    expect(decoded.getPixel(0, 0).a, 0);
    expect(decoded.getPixel(2, 2).a, 170);
    final bill = sample.copyWith(
        shopSignaturePath: file.path, cashPaid: 30000, balanceDue: 5000);
    for (final build in <List<pw.Widget> Function(PosInvoiceModel)>[
      _classicSections,
      _standardSections,
      PosLotusEconomyInvoicePdfLayout(
              scopeService: const PosInvoiceScopeService(),
              metalPrintSettings:
                  PrintTemplatePreviewFixtures.salesPrintSettings)
          .buildSections,
      PosLotusSignatureInvoicePdfLayout(
              scopeService: const PosInvoiceScopeService(),
              metalPrintSettings:
                  PrintTemplatePreviewFixtures.salesPrintSettings)
          .buildSections,
    ]) {
      final sections = build(bill);
      final fields = sections.expand(_text).map((n) => n.text.toPlainText());
      expect(fields, contains('AMOUNT IN WORDS'));
      expect(fields, contains('Rupees Thirty Five Thousand Only'));
      expect(fields, contains('Authorised Signatory'));
      expect(fields, contains('Your Trust. Our Commitment.'));
      expect(_walk(sections.last).whereType<pw.Image>(), hasLength(1));
      final missing =
          build(bill.copyWith(shopSignaturePath: '${dir.path}/missing.png'));
      expect(_walk(missing.last).whereType<pw.Image>(), isEmpty);
    }
    await file.writeAsBytes([0, 1, 2]);
    expect(StandardSignatureImage.load(file.path), isNull);
  });

  for (final signature in [false, true]) {
    final name = signature ? 'Signature' : 'Economy';
    test('$name shows one payment total and highlights only outstanding dues',
        () {
      List<pw.RichText> fields(PosInvoiceModel invoice, {bool hidden = false}) {
        const scope = PosInvoiceScopeService();
        final settings = PrintTemplatePreviewFixtures.salesPrintSettings;
        final page = signature
            ? PosLotusSignatureInvoicePdfLayout(
                scopeService: scope,
                metalPrintSettings: settings,
                suppressPaymentSettlement: hidden,
              ).build(invoice, includePolicyBlock: false)
            : PosLotusEconomyInvoicePdfLayout(
                scopeService: scope,
                metalPrintSettings: settings,
                suppressPaymentSettlement: hidden,
              ).build(invoice, includePolicyBlock: false);
        return [
          ..._text(page).where((w) => w.text.toPlainText() != ':'),
          for (final part in _walk(page).whereType<pw.Inseparable>())
            if (part.child case final pw.Table table)
              for (final row in table.children) ...row.children.expand(_text),
        ];
      }

      final bill = sample.copyWith(
        cashPaid: sample.grandTotal - 5000,
        balanceDue: 5000,
        promiseDate: DateTime(2027, 1, 5),
      );
      for (final invoice in [
        bill,
        bill.copyWith(promiseDate: null),
        bill.copyWith(cashPaid: 0, balanceDue: bill.grandTotal),
        sample.copyWith(promiseDate: bill.promiseDate)
      ]) {
        final nodes = fields(invoice);
        final labels = nodes.map((w) => w.text.toPlainText()).toList();
        expect(labels.where((s) => s == 'Total Payment Applied'), hasLength(1));
        final total = labels.indexOf('Total Payment Applied');
        final due = invoice.balanceDue > 0;
        for (final n in [nodes[total], nodes[total + 1]]) {
          expect(n.text.style?.color,
              due ? PdfColors.black : const PdfColor.fromInt(0xFF166534));
        }
        expect(labels.where((s) => s == 'Payment Due By'),
            hasLength(due && invoice.promiseDate != null ? 1 : 0));
        expect(labels.where((s) => s == 'Due Balance'), hasLength(due ? 1 : 0));
        if (due) {
          final index = labels.indexOf('Due Balance');
          expect(labels[index + 1],
              contains(invoice.cashPaid == 0 ? '35,000' : '5,000'));
          for (final node in [nodes[index], nodes[index + 1]]) {
            expect(node.text.style?.color, const PdfColor.fromInt(0xFFB91C1C));
            expect(node.text.style?.fontWeight, pw.FontWeight.bold);
          }
        }
      }
      final hidden =
          fields(bill, hidden: true).map((w) => w.text.toPlainText());
      for (final label in [
        'Total Payment Applied',
        'Due Balance',
        'Payment Due By'
      ]) {
        expect(hidden, isNot(contains(label)));
      }
    });
  }

  test('Standard frames stay equal for short and split payments', () async {
    for (final bill in [
      sample,
      sample.copyWith(
        cashPaid: 15000,
        upiPaid: 8000,
        cardPaid: 4000,
        advancePaid: 2000,
        dueCollectionPaid: 1000,
        lastDuePaymentAt: DateTime(2026, 12, 28),
        balanceDue: 5000,
      )
    ]) {
      final settlement = _standardSections(bill).whereType<pw.Stack>().single;
      final doc = pw.Document();
      doc.addPage(pw.Page(build: (_) => settlement));
      await doc.save();
      final row = settlement.children.whereType<pw.Positioned>().single.child!
          as pw.Row;
      final frames = row.children
          .whereType<pw.Expanded>()
          .map((w) => w.child!.box!)
          .toList();
      expect(frames, hasLength(2));
      expect(frames.first.width, greaterThan(0));
      expect(frames.first.height, greaterThan(0));
      expect(frames.first.width, closeTo(frames.last.width, .01));
      expect(frames.first.height, closeTo(frames.last.height, .01));
    }
  });

  test('Standard highlights both due balance fields only on unpaid bills', () {
    final bill = sample.copyWith(
      cashPaid: sample.grandTotal - 5000,
      balanceDue: 5000,
      promiseDate: DateTime(2027, 1, 5),
    );
    final fields = _standardSections(bill).expand(_text).toList();
    final due = fields.indexWhere((w) => w.text.toPlainText() == 'Due Balance');
    expect(due, greaterThan(1));
    expect(fields[due + 1].text.toPlainText(), '₹5,000');
    for (final node in fields.skip(due).take(2)) {
      expect(node.text.style?.color, const PdfColor.fromInt(0xFFB91C1C));
      expect(node.text.style?.fontWeight, pw.FontWeight.bold);
    }
    final applied = fields
        .indexWhere((w) => w.text.toPlainText() == 'Total Payment Applied');
    expect(applied, inInclusiveRange(0, due - 1));
    expect(fields[applied].text.style?.color, PdfColors.black);
    for (final sections in [
      _standardSections(sample),
      _standardSections(bill, suppressPaymentSettlement: true)
    ]) {
      expect(sections.expand(_text).map((w) => w.text.toPlainText()),
          isNot(contains('Due Balance')));
    }
  });

  test('Classic breaks down jewellery, tax and split payments, with due in red',
      () {
    final bill = sample.copyWith(
      billType: BillType.gst,
      grossAmount: 10200,
      totalMakingCharge: 1200,
      discountAmount: 200,
      taxableAmount: 10000,
      totalGst: 300,
      cgst: 150,
      sgst: 150,
      grandTotal: 10300,
      cashPaid: 4000,
      upiPaid: 1000,
      cardPaid: 2000,
      advancePaid: 500,
      dueCollectionPaid: 300,
      lastDuePaymentAt: DateTime(2026, 12, 28),
      balanceDue: 2500,
    );
    final table = statement(bill);
    expect(table.children.map((row) => row.children.length), [2, 2, 2]);
    expect(labels(table), [
      'PAYMENT DETAILS',
      'BILL SUMMARY',
      'Cash Received',
      '₹4,000',
      'UPI Received',
      '₹1,000',
      'Card Payment Received',
      '₹2,000',
      'Advance Applied',
      '₹500',
      'Due Payment Received',
      '₹300',
      'Total Payment Applied',
      '₹7,800',
      'Last Due Payment',
      '28 Dec 2026',
      'Jewellery Value',
      '₹9,000',
      'Making Charges',
      '₹1,200',
      'Discount',
      '- ₹200',
      'Taxable Value',
      '₹10,000',
      'Total GST @ 3%',
      '₹300',
      'DUE BALANCE',
      '₹2,500',
      'GRAND TOTAL',
      '₹10,300',
    ]);
    for (final node in _text(table.children.last.children.first)) {
      expect(node.text.style!.color, const PdfColor.fromInt(0xFFB91C1C));
    }
    final hidden = statement(bill, hidden: true);
    expect(hidden.children.map((row) => row.children.length), [1, 1, 1]);
    expect(labels(hidden), isNot(contains('PAYMENT DETAILS')));
    expect(labels(hidden).last, '₹10,300');
  });

  test('Classic shows exchange, cross-metal credits, rounding and refunds once',
      () {
    final bill = sample.copyWith(
      grossAmount: 10000,
      taxableAmount: 10000,
      grandTotal: 10000,
      totalTradeInDeduction: 11500,
      crossMetalAdjustmentDeduction: -250,
      roundOffAmount: -.5,
      cashPaid: 0,
      balanceDue: 0,
    );
    final fields = labels(statement(bill));
    expect(
        fields,
        containsAllInOrder([
          'Payment Received',
          'None',
          'Metal Exchange Adjustment',
          '- ₹11,500',
          'Cross-Metal Adjustment',
          '+ ₹250',
          'Round-Off Adjustment',
          '- ₹0.50',
          'REFUND PAYABLE',
          '₹1,250.50',
        ]));
    expect(fields.where((s) => s == 'REFUND PAYABLE'), hasLength(1));
    final scoped = labels(statement(bill.copyWith(isMetalScopedCopy: true)));
    expect(scoped, contains('ADJUSTED IN FINAL BILL'));
    expect(scoped, isNot(contains('REFUND PAYABLE')));
    final credit = labels(
        statement(bill.copyWith(totalTradeInDeduction: 0, roundOffAmount: 0)));
    expect(credit.last, '₹10,250');
  });

  test(
      'Classic paid invoice retains settlement method and never labels a zero balance due',
      () {
    final paid = sample.copyWith(
      changeSettlementAmount: 500,
      changeSettlementMethod: RefundMethod.upi,
      changeSettlementPaymentMode: PaymentMode.cash,
    );
    final fields = labels(statement(paid));
    expect(
        fields,
        containsAllInOrder([
          'Excess Payment Settlement',
          '₹500',
          'Settlement',
          'Returned to customer through UPI',
          'Received Through',
          'Cash',
          'TOTAL PAYMENT APPLIED',
          '₹35,000',
          'GRAND TOTAL',
          '₹35,000'
        ]));
    expect(fields, isNot(contains('DUE BALANCE')));
    final wholesale =
        labels(statement(paid.copyWith(billingMode: BillingMode.wholesale)));
    expect(wholesale, contains('Labour Charges'));
    expect(wholesale, isNot(contains('Making Charges')));
  });

  test('Classic exports with empty optional HSN and purity cells', () async {
    final settings = PrintTemplatePreviewFixtures.salesPrintSettings;
    settings[MetalType.gold]!.showHsnCode = true;
    sample.saleItems.first
      ..setInvoiceHsnCode(null)
      ..purityCtrl.clear();
    final bytes = await const PosInvoicePdfBuilder().build(
      invoice: sample.copyWith(billType: BillType.gst),
      options: PosInvoicePdfBuildOptions(
        templateId: PrintTemplateRegistry.lotusClassic.id,
        format: PrintFormat.a4,
        copies: 1,
        includeDuplicateStamp: false,
        metalPrintSettings: settings,
      ),
    );
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });

  test('unreadable logo and long invoice references still produce a PDF',
      () async {
    final dir = await Directory.systemTemp.createTemp('lotus-classic-print-');
    addTearDown(() => dir.delete(recursive: true));
    final file = await File('${dir.path}/logo.png').writeAsBytes([1, 2, 3]);
    final bytes = await const PosInvoicePdfBuilder().build(
      invoice: sample.copyWith(
          shopLogoPath: file.path,
          invoiceNumber: 'PREVIEW-PATNA-SALES-2026-2027-0000000098'),
      options: PosInvoicePdfBuildOptions(
          templateId: PrintTemplateRegistry.lotusClassic.id,
          format: PrintFormat.a4,
          copies: 1,
          includeDuplicateStamp: false,
          metalPrintSettings: PrintTemplatePreviewFixtures.salesPrintSettings),
    );
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  });
}
