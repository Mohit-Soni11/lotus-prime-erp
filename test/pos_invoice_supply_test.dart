import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/tax/gst_jurisdiction.dart';
import 'package:lotus_erp/features/print_templates/application/preview/print_template_preview_fixtures.dart';
import 'package:lotus_erp/features/sales_pos/application/pdf/pos_invoice_financial_breakdown.dart';
import 'package:lotus_erp/features/sales_pos/application/pdf/pos_invoice_tax_display_policy.dart';
import 'package:lotus_erp/features/sales_pos/application/services/pos_invoice_scope_service.dart';
import 'package:lotus_erp/features/sales_pos/domain/services/sales_invoice_tax_policy.dart';
import 'package:lotus_erp/features/settings/billing_setup/shop_info/domain/shop_print_information.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_models/sales_pos_models.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late PosInvoiceModel local;
  setUp(() {
    local = PrintTemplatePreviewFixtures.salesInvoice(
            ShopPrintDocumentProfile.empty)
        .copyWith(
            billType: BillType.gst,
            shopStateCode: '10',
            customerStateCode: '10',
            placeOfSupply: 'Bihar',
            customerCity: 'Station Road, Patna, Bihar, 800001',
            taxableAmount: 50000,
            totalGst: 1500,
            cgst: 750,
            sgst: 750);
    addTearDown(() {
      for (final item in local.saleItems) {
        item.dispose();
      }
    });
  });
  test('same state suppresses supply without losing recipient state and code',
      () {
    final s = PosInvoiceSupply.fromInvoice(local);
    expect(s.place, isEmpty);
    expect(s.address, 'Station Road, Patna\nBihar (10) 800001');
    expect(s.requiresAddress, isTrue);
    expect(local.placeOfSupply, 'Bihar');
    final low = local.copyWith(taxableAmount: 49999.99);
    final ordinary = PosInvoiceSupply.fromInvoice(low);
    expect(ordinary.address, 'Station Road, Patna\nBihar 800001');
    expect(ordinary.requiresAddress, isFalse);
    final requested = PosInvoiceSupply.fromInvoice(
        low.copyWith(recipientDetailsRequested: true));
    expect(requested.requiresAddress, isTrue);
    expect(requested.address, s.address);
    expect(
        SalesInvoiceTaxPolicy.recipientIssue(
            type: BillType.gst,
            taxableAmount: 49999.99,
            gstin: '',
            name: 'Customer',
            address: '',
            requested: true),
        contains('address'));
  });
  test('supply snapshot takes priority over GSTIN and updated address', () {
    final inter = local.copyWith(
        customerStateCode: '20',
        placeOfSupply: 'Jharkhand',
        customerGstin: '10AAAAA0000A1Z5',
        cgst: 0,
        sgst: 0);
    final gst = PosInvoiceSupply.fromInvoice(inter);
    expect(gst.place, 'Jharkhand');
    expect(gst.address, isNot(contains('(10)')));
    expect(gst.requiresAddress, isFalse);
    final normal =
        PosInvoiceSupply.fromInvoice(inter.copyWith(billType: BillType.normal));
    expect(normal.place, isEmpty);
    expect(normal.address, isNot(contains('(10)')));
  });
  test('old bills use known states and never infer a state from a house number',
      () {
    final older = local.copyWith(
        shopStateCode: '',
        shopGstin: '10AAAAA0000A1Z5',
        customerStateCode: '',
        placeOfSupply: '');
    expect(PosInvoiceSupply.fromInvoice(older).place, isEmpty);
    expect(
        PosInvoiceSupply.fromInvoice(older.copyWith(
                customerCity: '10 Church Rd, Ranchi, Jharkhand 834001, India'))
            .place,
        'Jharkhand');
    expect(
        GstJurisdictionResolver.stateCodeFromAddress(
            '20 Bihar Road, Patna 800001'),
        isEmpty);
    expect(
        GstJurisdictionResolver.stateCodeFromAddress(
            '10 Highway, Kolkata, West Bengal, 700 001'),
        '19');
    expect(PosInvoiceSupply.fromInvoice(older.copyWith(customerCity: '')).place,
        isEmpty);
  });
  test('B2C threshold is inclusive and calculated before GST', () {
    String? issue(
            {String name = '',
            String address = '',
            double taxable = 50000,
            String gstin = '',
            BillType type = BillType.gst}) =>
        SalesInvoiceTaxPolicy.recipientIssue(
            type: type,
            taxableAmount: taxable,
            gstin: gstin,
            name: name,
            address: address);
    expect(issue(taxable: 49999.99), isNull);
    expect(issue(), contains('name'));
    expect(issue(name: 'Walk-in Customer'), contains('name'));
    expect(issue(name: 'Test', address: 'Bihar, 800001'), contains('address'));
    expect(issue(name: 'Test', address: '20 Market Road, Ranchi'),
        contains('state'));
    expect(
        issue(
            name: 'Test', address: '20 Market Road, Ranchi, Jharkhand, 834001'),
        isNull);
    expect(issue(gstin: '20AAAAA0000A1Z5'), isNull);
    expect(issue(gstin: 'invalid'), contains('valid GSTIN'));
    expect(issue(type: BillType.normal), isNull);
  });
  test('metal copies preserve IGST and the original threshold', () {
    final silver = SaleItemModel(metal: MetalType.silver)
      ..grossCtrl.text = '10'
      ..rateCtrl.text = '2000';
    addTearDown(silver.dispose);
    final gross = local.saleItems.first.totalValue + silver.totalValue;
    final source = local.copyWith(
        saleItems: [...local.saleItems, silver],
        grossAmount: gross,
        taxableAmount: gross,
        totalGst: gross * .03,
        cgst: 0,
        sgst: 0,
        grandTotal: gross * 1.03,
        customerStateCode: '20',
        placeOfSupply: 'Jharkhand',
        customerCity: 'Main Road, Ranchi, Jharkhand');
    final copies =
        const PosInvoiceScopeService().scopedInvoicesForAllMetals(source);
    expect(copies, hasLength(2));
    for (final copy in copies) {
      expect(copy.taxableAmount, lessThan(50000));
      expect(copy.igst, closeTo(copy.totalGst, .005));
      expect(PosInvoiceFinancialBreakdown.combinedGstLabel(copy), 'IGST 3%');
      final s = PosInvoiceSupply.fromInvoice(copy);
      expect(s.requiresAddress, isTrue);
      expect(s.address, 'Main Road, Ranchi\nJharkhand (20)');
      expect(s.place, 'Jharkhand');
    }
  });
}
