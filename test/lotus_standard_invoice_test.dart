import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/print_templates/application/preview/print_template_preview_fixtures.dart';
import 'package:lotus_erp/features/print_templates/domain/print_template_registry.dart';
import 'package:lotus_erp/features/sales_pos/application/pdf/pos_invoice_pdf_builder.dart';
import 'package:lotus_erp/features/sales_pos/application/pdf/pos_invoice_print_config.dart';
import 'package:lotus_erp/features/sales_pos/application/pdf/pos_invoice_policy_style.dart';
import 'package:lotus_erp/features/sales_pos/application/pdf/standard/standard_amount_words.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_models/pos_invoice_model.dart';
import 'package:lotus_erp/models/sales_orders/sales_pos_models/sales_pos_models.dart';
import 'package:lotus_erp/features/settings/billing_setup/shop_info/domain/shop_print_information.dart';
import 'package:lotus_erp/models/setting/billing_setup/sales_billing_model.dart';
import 'package:lotus_erp/models/setting/billing_setup/silver_invoice_policy_copy.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
      'each invoice has its own terms style, with the same fallback as the bill',
      () {
    final templates = PrintTemplateRegistry.templates
        .where((t) => t.supports(PrintTemplateDocumentType.salesInvoice));
    expect(templates.map((t) => InvoicePolicyStyle.forTemplate(t.id)).toSet(),
        hasLength(templates.length));
    expect(
        InvoicePolicyStyle.forTemplate('legacy'), InvoicePolicyStyle.classic);
    expect(
        InvoicePolicyStyle.forTemplate(PrintTemplateRegistry.lotusStandard.id),
        InvoicePolicyStyle.standard);
    expect(
        InvoicePolicyStyle.forTemplate(PrintTemplateRegistry.lotusEconomy.id),
        InvoicePolicyStyle.economy);
    expect(
        InvoicePolicyStyle.forTemplate(PrintTemplateRegistry.lotusSignature.id),
        InvoicePolicyStyle.signature);
  });

  test('spells Indian currency and paise without losing precision', () {
    expect(StandardAmountWords.rupees(0), 'Rupees Zero Only');
    expect(StandardAmountWords.rupees(1.05), 'Rupees One and Five Paise Only');
    expect(StandardAmountWords.rupees(12345678.90),
        'Rupees One Crore Twenty Three Lakh Forty Five Thousand Six Hundred Seventy Eight and Ninety Paise Only');
  });

  for (final template in [
    PrintTemplateRegistry.lotusStandard,
    PrintTemplateRegistry.lotusClassic,
    PrintTemplateRegistry.lotusSignature,
    PrintTemplateRegistry.lotusEconomy,
  ]) {
    test('${template.id} invoice spans long jewellery tables across A4 pages',
        () async {
      final invoice = PrintTemplatePreviewFixtures.salesInvoice(
        ShopPrintDocumentProfile.empty,
      );
      final items = <SaleItemModel>[];
      try {
        for (var index = 0; index < 65; index++) {
          final item = SaleItemModel(metal: MetalType.gold);
          item.descCtrl.text = 'Gold jewellery item ${index + 1}';
          item.pcsCtrl.text = '1';
          item.purityCtrl.text = '22KT';
          item.grossCtrl.text = '2.000';
          item.rateCtrl.text = '10000';
          items.add(item);
        }
        final longInvoice = invoice.copyWith(saleItems: items);
        final pdf = await const PosInvoicePdfBuilder().build(
          invoice: longInvoice,
          options: PosInvoicePdfBuildOptions(
            format: PrintFormat.a4,
            copies: 1,
            includeDuplicateStamp: false,
            templateId: template.id,
            metalPrintSettings: PrintTemplatePreviewFixtures.salesPrintSettings,
          ),
        );
        final pageMarkers = RegExp(r'/Type\s*/Page\b')
            .allMatches(String.fromCharCodes(pdf))
            .length;
        expect(pageMarkers, greaterThan(1));
      } finally {
        for (final item in items) {
          item.dispose();
        }
        for (final item in invoice.saleItems) {
          item.dispose();
        }
      }
    });
  }

  test('Standard invoice embeds configured shop logo and signature', () async {
    final invoice = PrintTemplatePreviewFixtures.salesInvoice(
      ShopPrintDocumentProfile.empty,
    );
    try {
      final options = PosInvoicePdfBuildOptions(
        format: PrintFormat.a4,
        copies: 1,
        includeDuplicateStamp: false,
        templateId: PrintTemplateRegistry.lotusStandard.id,
        metalPrintSettings: PrintTemplatePreviewFixtures.salesPrintSettings,
      );
      final plain = await const PosInvoicePdfBuilder().build(
        invoice: invoice,
        options: options,
      );
      final branded = await const PosInvoicePdfBuilder().build(
        invoice: invoice.copyWith(
          shopLogoPath: 'lib/logo/1.png',
          shopSignaturePath: 'lib/logo/2.png',
        ),
        options: options,
      );
      expect(branded.length, greaterThan(plain.length + 100000));
    } finally {
      for (final item in invoice.saleItems) {
        item.dispose();
      }
    }
  });

  test('Standard customer details fit on A4 with PAN and Aadhaar', () async {
    final invoice = PrintTemplatePreviewFixtures.salesInvoice(
      ShopPrintDocumentProfile.empty,
    ).copyWith(
      customerName: 'REYANSH SONI',
      customerCity: 'Main Road, Patna, Bihar 800001',
      customerMobile: '9876543210',
      customerPan: 'ABCDE1234F',
      customerAadhaar: '1234 5678 9012',
    );
    try {
      final pdf = await const PosInvoicePdfBuilder().build(
        invoice: invoice,
        options: PosInvoicePdfBuildOptions(
          format: PrintFormat.a4,
          copies: 1,
          includeDuplicateStamp: false,
          templateId: PrintTemplateRegistry.lotusStandard.id,
          metalPrintSettings: PrintTemplatePreviewFixtures.salesPrintSettings,
        ),
      );
      expect(
        RegExp(r'/Type\s*/Page\b').allMatches(String.fromCharCodes(pdf)),
        hasLength(1),
      );
    } finally {
      for (final item in invoice.saleItems) {
        item.dispose();
      }
    }
  });

  test('Standard GST invoice renders customer metal settlement', () async {
    final invoice = PrintTemplatePreviewFixtures.salesInvoice(
      ShopPrintDocumentProfile.empty,
    );
    invoice.saleItems.first.descCtrl.text = 'H.W.';
    invoice.saleItems.first.setInvoiceHsnCode('71131910');
    invoice.saleItems.first.setHuidText('FRD14M');
    final exchange = TradeInItemModel(metal: MetalType.gold);
    exchange.descCtrl.text = 'Old Gold Ring';
    exchange.grossCtrl.text = '1.000';
    exchange.purityCtrl.text = '100';
    exchange.rateCtrl.text = '5000';
    try {
      final taxable = invoice.taxableAmount;
      final gst = (taxable * 0.03 * 100).round() / 100;
      final pdf = await const PosInvoicePdfBuilder().build(
        invoice: invoice.copyWith(
          billType: BillType.gst,
          customerGstin: '10ABCDE1234F1Z5',
          tradeInItems: [exchange],
          cgst: gst / 2,
          sgst: gst / 2,
          totalGst: gst,
          grandTotal: taxable + gst,
          totalTradeInDeduction: exchange.totalValue,
        ),
        options: PosInvoicePdfBuildOptions(
          format: PrintFormat.a4,
          copies: 1,
          includeDuplicateStamp: false,
          templateId: PrintTemplateRegistry.lotusStandard.id,
          metalPrintSettings: {
            MetalType.gold: BillSettings(
              showGstBreakup: true,
              showHsnCode: true,
              showFineWeight: true,
              showExchangeBreakdown: true,
            ),
          },
        ),
      );
      expect(String.fromCharCodes(pdf.take(4)), '%PDF');
      expect(pdf.length, greaterThan(1000));
      expect(
        RegExp(r'/Type\s*/Page\b').allMatches(String.fromCharCodes(pdf)),
        hasLength(1),
      );
    } finally {
      exchange.dispose();
      for (final item in invoice.saleItems) {
        item.dispose();
      }
    }
  });

  test('Standard payment boxes fit advance, exchange and due on A4', () async {
    final invoice = PrintTemplatePreviewFixtures.salesInvoice(
      ShopPrintDocumentProfile.empty,
    );
    final exchange = TradeInItemModel(metal: MetalType.gold);
    exchange.descCtrl.text = 'Old Gold Ring';
    exchange.grossCtrl.text = '1.000';
    exchange.purityCtrl.text = '100';
    exchange.rateCtrl.text = '5000';
    try {
      final pdf = await const PosInvoicePdfBuilder().build(
        invoice: invoice.copyWith(
          tradeInItems: [exchange],
          discountAmount: 1000,
          taxableAmount: 34000,
          grandTotal: 34000,
          totalTradeInDeduction: exchange.totalValue,
          cashPaid: 10000,
          upiPaid: 5000,
          advancePaid: 5000,
          balanceDue: 9000,
          promiseDate: DateTime(2026, 12, 20),
        ),
        options: PosInvoicePdfBuildOptions(
          format: PrintFormat.a4,
          copies: 1,
          includeDuplicateStamp: false,
          templateId: PrintTemplateRegistry.lotusStandard.id,
          metalPrintSettings: {
            MetalType.gold: BillSettings(showExchangeBreakdown: true),
          },
        ),
      );
      expect(
        RegExp(r'/Type\s*/Page\b').allMatches(String.fromCharCodes(pdf)),
        hasLength(1),
      );
    } finally {
      exchange.dispose();
      for (final item in invoice.saleItems) {
        item.dispose();
      }
    }
  });

  for (final template in [
    PrintTemplateRegistry.lotusStandard,
    PrintTemplateRegistry.lotusClassic,
    PrintTemplateRegistry.lotusSignature,
    PrintTemplateRegistry.lotusEconomy,
  ]) {
    test(
        '${template.id} Gold policy keeps both languages on the second A4 page',
        () async {
      final invoice = PrintTemplatePreviewFixtures.salesInvoice(
        ShopPrintDocumentProfile.empty,
      );
      try {
        final pdf = await const PosInvoicePdfBuilder().build(
          invoice: invoice.copyWith(billType: BillType.gst),
          options: PosInvoicePdfBuildOptions(
            format: PrintFormat.a4,
            copies: 1,
            includeDuplicateStamp: false,
            templateId: template.id,
            metalPrintSettings: {
              MetalType.gold: BillSettings.fromSalesBilling(
                SalesBillingModel.defaultFor(BillingMetal.gold),
              ),
            },
          ),
        );
        expect(
          RegExp(r'/Type\s*/Page\b').allMatches(String.fromCharCodes(pdf)),
          hasLength(2),
        );
      } finally {
        for (final item in invoice.saleItems) {
          item.dispose();
        }
      }
    });

    test('${template.id} fits 120 short custom clauses on one A4 policy page',
        () async {
      final invoice = PrintTemplatePreviewFixtures.salesInvoice(
          ShopPrintDocumentProfile.empty);
      try {
        final pdf = await const PosInvoicePdfBuilder().build(
          invoice: invoice,
          options: PosInvoicePdfBuildOptions(
            format: PrintFormat.a4,
            copies: 1,
            includeDuplicateStamp: false,
            templateId: template.id,
            metalPrintSettings: {
              MetalType.gold: BillSettings(
                termsAndConditions: List.generate(120,
                        (i) => 'Clause ${i + 1} for a demonstration invoice.')
                    .join('\n'),
                returnPolicyText: 'Sample return terms.',
                buybackPolicyText: 'Sample buyback terms.',
              )
            },
          ),
        );
        expect(RegExp(r'/Type\s*/Page\b').allMatches(String.fromCharCodes(pdf)),
            hasLength(2));
      } finally {
        for (final item in invoice.saleItems) {
          item.dispose();
        }
      }
    });

    test(
        '${template.id} Silver policy keeps both languages on the second A4 page',
        () async {
      expect(SilverInvoicePolicyCopy.clauses, hasLength(5));
      expect(SilverInvoicePolicyCopy.text, contains('50% deduction: Exchange'));
      expect(
          SilverInvoicePolicyCopy.text, contains('40% कटौती: कैश बायबैक पर'));
      expect(SilverInvoicePolicyCopy.text, isNot(contains('Without hallmark')));
      expect(SilverInvoicePolicyCopy.text, isNot(contains('हॉलमार्क')));
      final invoice = PrintTemplatePreviewFixtures.salesInvoice(
        ShopPrintDocumentProfile.empty,
      );
      final silver = SaleItemModel(metal: MetalType.silver);
      silver.descCtrl.text = 'Silver Ring';
      silver.pcsCtrl.text = '1';
      silver.purityCtrl.text = '925';
      silver.grossCtrl.text = '10.000';
      silver.rateCtrl.text = '100';
      try {
        final pdf = await const PosInvoicePdfBuilder().build(
          invoice:
              invoice.copyWith(billType: BillType.gst, saleItems: [silver]),
          options: PosInvoicePdfBuildOptions(
            format: PrintFormat.a4,
            copies: 1,
            includeDuplicateStamp: false,
            templateId: template.id,
            metalPrintSettings: {
              MetalType.silver: BillSettings.fromSalesBilling(
                SalesBillingModel.defaultFor(BillingMetal.silver),
              ),
            },
          ),
        );
        expect(
          RegExp(r'/Type\s*/Page\b').allMatches(String.fromCharCodes(pdf)),
          hasLength(2),
        );
      } finally {
        silver.dispose();
        for (final item in invoice.saleItems) {
          item.dispose();
        }
      }
    });
  }

  for (final template in [
    PrintTemplateRegistry.lotusClassic,
    PrintTemplateRegistry.lotusSignature
  ]) {
    test(
        '${template.id} fits all four metal policies and the QR on one A4 terms page',
        () async {
      final invoice = PrintTemplatePreviewFixtures.salesInvoice(
          ShopPrintDocumentProfile.empty);
      final items = [
        for (final metal in MetalType.values)
          SaleItemModel(metal: metal)
            ..descCtrl.text = '${metal.name} Ring'
            ..pcsCtrl.text = '1'
            ..grossCtrl.text = '1'
            ..rateCtrl.text = '100'
      ];
      try {
        final pdf = await const PosInvoicePdfBuilder().build(
          invoice: invoice.copyWith(saleItems: items, shopPrintFields: const [
            ShopPrintDocumentField(
                id: 'social_media_qr',
                label: 'Social Media QR',
                value: 'Instagram: @example',
                group: ShopPrintFieldGroup.social),
          ]),
          options: PosInvoicePdfBuildOptions(
            format: PrintFormat.a4,
            copies: 1,
            includeDuplicateStamp: false,
            templateId: template.id,
            metalPrintSettings: {
              for (final metal in MetalType.values)
                metal: BillSettings.fromSalesBilling(
                    SalesBillingModel.defaultFor(metal.name))
            },
          ),
        );
        expect(RegExp(r'/Type\s*/Page\b').allMatches(String.fromCharCodes(pdf)),
            hasLength(2));
      } finally {
        for (final item in [...items, ...invoice.saleItems]) {
          item.dispose();
        }
      }
    });
  }

  for (final format in PrintFormat.values) {
    test('$format keeps mixed Gold and Silver terms on one sheet when enabled',
        () async {
      final invoice = PrintTemplatePreviewFixtures.salesInvoice(
          ShopPrintDocumentProfile.empty);
      final silver = SaleItemModel(metal: MetalType.silver)
        ..descCtrl.text = 'Silver Ring'
        ..pcsCtrl.text = '1'
        ..grossCtrl.text = '1'
        ..rateCtrl.text = '100';
      try {
        final mixed = invoice.copyWith(saleItems: [
          invoice.saleItems.first,
          silver
        ], shopPrintFields: const [
          ShopPrintDocumentField(
              id: 'social_media_qr',
              label: 'Social Media QR',
              value: 'Instagram: @example',
              group: ShopPrintFieldGroup.social),
        ]);
        Future<int> pages(bool enabled) async {
          final pdf = await const PosInvoicePdfBuilder().build(
              invoice: mixed,
              options: PosInvoicePdfBuildOptions(
                format: format,
                copies: 1,
                includeDuplicateStamp: false,
                metalPrintSettings: {
                  for (final metal in [MetalType.gold, MetalType.silver])
                    metal: BillSettings.fromSalesBilling(
                        SalesBillingModel.defaultFor(metal.name))
                      ..printTermsAndConditions = enabled,
                },
              ));
          return RegExp(r'/Type\s*/Page\b')
              .allMatches(String.fromCharCodes(pdf))
              .length;
        }

        if (format == PrintFormat.a4) {
          expect(await pages(true), 2);
        } else {
          final receipt = await pages(false);
          expect(await pages(true), receipt + 1);
        }
      } finally {
        silver.dispose();
        for (final item in invoice.saleItems) {
          item.dispose();
        }
      }
    });
  }
}
