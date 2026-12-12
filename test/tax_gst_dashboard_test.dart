import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/tax_gst/domain/tax_gst_registration_details.dart';
import 'package:lotus_erp/models/setting/tax_gst/gst_slab_model.dart';
import 'package:lotus_erp/models/setting/tax_gst/hsn_code_model.dart';
import 'package:lotus_erp/features/settings/billing_setup/shop_info/data/shop_print_information_repository.dart';
import 'package:lotus_erp/ui/settings/tax_gst/widgets/tax_gst_registration_card.dart';
import 'package:lotus_erp/ui/settings/tax_gst/widgets/tax_gst_rate_card.dart';
import 'package:lotus_erp/ui/settings/tax_gst/widgets/tax_gst_hsn_card.dart';
import 'package:lotus_erp/ui/settings/tax_gst/widgets/tax_gst_dashboard_panel.dart';
import 'package:lotus_erp/ui/settings/tax_gst/widgets/tax_gst_equal_height_card_pair.dart';
import 'package:lotus_erp/ui/settings/tax_gst/widgets/tax_gst_dialog_theme.dart';
import 'package:lotus_erp/ui/settings/tax_gst/widgets/tax_gst_usage_dropdown.dart';
import 'package:lotus_erp/theme/settings/tax_gst/tax_gst_strings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Shop Profile wins over editable registration fallback', () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.taxGstDao.saveRegistrationFallback(
      gstin: '10AAAAA0000A1Z5',
      legalName: 'Fallback Name',
      taxpayerType: 'Regular',
      stateCode: '10',
      stateName: 'Bihar',
      address: 'Fallback Address',
    );
    final config = await db.taxGstDao.fetchConfig();
    final details = TaxGstRegistrationDetails.resolve(const {
      'basic_info': {'logo_path': 'logo.png', 'logo_shape': 'circle'},
      'tax_compliance': {
        'gstin': '27BBBBB0000B1Z5',
        'legal_name': 'Profile Name',
      },
    }, config);

    expect(details.gstin, '27BBBBB0000B1Z5');
    expect(details.registeredName, 'Profile Name');
    expect(details.state, 'Maharashtra');
    expect(details.logoShape, 'circle');
    expect(details.isProfileField('gstin'), isTrue);
    expect(details.isProfileField('address'), isFalse);
  });

  test('NIL Shop Profile fields remain editable missing values', () {
    final details = TaxGstRegistrationDetails.resolve(const {
      'basic_info': {'display_name': 'Anjali Jewellers', 'legal_name': 'NIL'},
      'tax_compliance': {'gstin': 'NIL', 'legal_name': 'NIL'},
      'address': {'state': 'Bihar'},
    }, null);
    expect(details.registeredName, isEmpty);
    expect(details.gstin, isEmpty);
    expect(details.isProfileField('registeredName'), isFalse);
    expect(details.isProfileField('gstin'), isFalse);
    expect(details.shopName, 'Anjali Jewellers');
  });

  test(
      'billing rates default to gold and silver while HSN keeps four categories',
      () {
    final rates = defaultGstSlabModels();
    final codes = defaultHsnCodeModels();
    expect(rates.map((item) => item.category), [
      'Gold Jewellery',
      'Silver Jewellery',
    ]);
    expect(rates.every((item) => item.rate == '3%'), isTrue);
    expect(codes.map((item) => item.hsnCode), [
      '71131911',
      '71131141',
      '71131921',
      '71131913',
    ]);
    expect(codes.every((item) => item.hsnCode.length == 8), isTrue);
  });

  test('untouched legacy defaults upgrade without changing custom rates', () {
    final oldRates = jsonEncode(const [
      GstSlabModel(category: 'Gold Jewellery', rate: '3%'),
      GstSlabModel(category: 'Silver Jewellery', rate: '3%'),
      GstSlabModel(category: 'Diamond/Gemstones', rate: '3%'),
      GstSlabModel(category: 'Platinum Jewellery', rate: '3%'),
      GstSlabModel(category: 'Imitation Jewellery', rate: '3%'),
      GstSlabModel(category: 'Making Charges', rate: '5%'),
      GstSlabModel(category: 'Coins & Bars', rate: '3%'),
      GstSlabModel(category: 'Repair Services', rate: '18%'),
      GstSlabModel(category: 'Other Services', rate: '18%'),
    ].map((entry) => entry.toMap()).toList());
    final migrated = gstSlabListFromJson(oldRates);
    expect(migrated.map((item) => item.category), [
      'Gold Jewellery',
      'Silver Jewellery',
      'Making Charges',
      'Repair Services',
    ]);
    expect(migrated.last.rate, '18%');
    final custom = gstSlabListToJson([
      ...gstSlabListFromJson(oldRates),
      const GstSlabModel(category: 'Kundan Jewellery', rate: '1%'),
    ]);
    expect(gstSlabListFromJson(custom).last,
        const GstSlabModel(category: 'Kundan Jewellery', rate: '1%'));
  });

  test('saved version 2 removes old jewellery defaults but keeps custom rates',
      () {
    final previous = jsonEncode({
      'version': 2,
      'rates': const [
        GstSlabModel(category: 'Gold Jewellery', rate: '4%'),
        GstSlabModel(category: 'Silver Jewellery', rate: '3%'),
        GstSlabModel(category: 'Platinum Jewellery', rate: '3%'),
        GstSlabModel(category: 'Diamond Jewellery', rate: '3%'),
        GstSlabModel(category: 'Making Charges', rate: '1%'),
        GstSlabModel(category: 'Repair Services', rate: '10%'),
      ].map((entry) => entry.toMap()).toList(),
    });
    final migrated = gstSlabListFromJson(previous);
    expect(migrated.map((item) => item.category), [
      'Gold Jewellery',
      'Silver Jewellery',
      'Making Charges',
      'Repair Services',
    ]);
    expect(migrated.map((item) => item.rate), ['4%', '3%', '1%', '10%']);
  });

  test('custom GST rate persists and old short HSN upgrades to full code',
      () async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.taxGstDao.saveSlabsOnly(gstSlabListToJson([
      ...defaultGstSlabModels(),
      const GstSlabModel(category: 'Kundan Jewellery', rate: '1%'),
    ]));
    await db.taxGstDao.saveHsnOnly(hsnListToJson(const [
      HsnCodeModel(category: 'Gold Jewellery', hsnCode: '7113', gstRate: '3%'),
    ]));
    final config = await db.taxGstDao.fetchConfig();
    expect(gstSlabListFromJson(config?.gstSlabsJson).last.category,
        'Kundan Jewellery');
    expect(hsnListFromJson(config?.hsnCodesJson).first.hsnCode, '71131911');
  });

  test('new custom categories survive legacy cleanup names', () {
    final rates = gstSlabListFromJson(gstSlabListToJson([
      ...defaultGstSlabModels(),
      const GstSlabModel(category: 'Making Charges', rate: '1%'),
    ]));
    expect(rates.last.category, 'Making Charges');
    final codes = hsnListFromJson(hsnListToJson([
      ...defaultHsnCodeModels(),
      const HsnCodeModel(
        category: 'Repair Services',
        hsnCode: '998722',
        gstRate: '18%',
        appliesTo: TaxGstStrings.hsnAppliesRepairService,
      ),
    ]));
    expect(codes.last.category, 'Repair Services');
  });

  test('missing Shop Profile GSTIN reaches invoice print profile', () async {
    SharedPreferences.setMockInitialValues({
      'lotus_erp_permanent_tenant_id': 'tax_print_test',
    });
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await db.taxGstDao.saveRegistrationFallback(
      gstin: '10ABCDE1234F1Z5',
      legalName: 'Tax Fallback Jewellers',
      address: 'Patna, Bihar',
    );
    final repository = ShopPrintInformationRepository(
      db: db,
      shopSetupLoader: (_) async => const {
        'basic_info': {
          'display_name': 'Lotus Jewellers',
          'legal_name': 'NIL',
        },
        'tax_compliance': {'gstin': 'NIL'},
        'address': {'addr1': 'NIL'},
      },
    );

    final profile = await repository.loadDocumentProfile();
    expect(profile.gstin, '10ABCDE1234F1Z5');
    expect(profile.valueOf('legal_name'), 'Tax Fallback Jewellers');
    expect(profile.valueOf('business_address'), 'Patna, Bihar');
  });

  testWidgets('registration and billing cards fit desktop layout',
      (tester) async {
    var addTapped = false;
    tester.view.physicalSize = const Size(1920, 1080);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final details = TaxGstRegistrationDetails.resolve(const {
      'basic_info': {
        'display_name': 'Anjali Jewellers',
        'logo_shape': 'square'
      },
      'tax_compliance': {'gstin': '10ABCDE1234F1Z5'},
    }, null);
    await tester.pumpWidget(MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
            body: SingleChildScrollView(
          child: Column(children: [
            TaxGstRegistrationCard(details: details, onEditMissing: () {}),
            TaxGstRateCard(
              rates: [
                ...defaultGstSlabModels(),
                const GstSlabModel(category: 'Making Charges', rate: '1%'),
                const GstSlabModel(category: 'Repair Services', rate: '10%'),
                const GstSlabModel(category: 'Kundan Jewellery', rate: '3%'),
              ],
              onAdd: () => addTapped = true,
              onEdit: (_) {},
              onDelete: (_) {},
            ),
            TaxGstHsnCard(
              codes: defaultHsnCodeModels(),
              onAdd: () {},
              onEdit: (_) {},
              onDelete: (_) {},
            ),
          ]),
        ))));
    expect(find.text('GST Registration Details'), findsOneWidget);
    expect(find.text('GST Rate for Billing'), findsOneWidget);
    expect(find.text('HSN Code Master'), findsOneWidget);
    expect(find.text('Jewellery rates applied in New Sales'), findsNothing);
    expect(find.text('Invoice item and service classifications'), findsNothing);
    await tester.tap(find.text('Add GST Rate'));
    expect(addTapped, isTrue);
    expect(find.byTooltip('Delete Making Charges'), findsNothing);
    expect(find.byTooltip('Delete Repair Services'), findsNothing);
    expect(find.byTooltip('Delete Kundan Jewellery'), findsOneWidget);
    expect(
      tester.getTopRight(find.byType(TaxGstRateCard)).dx -
          tester.getTopRight(find.byTooltip('Edit Making Charges GST rate')).dx,
      lessThan(55),
    );
    expect(
      tester.getTopRight(find.byType(TaxGstHsnCard)).dx -
          tester.getTopRight(find.byTooltip('Edit Gold Jewellery')).dx,
      lessThan(55),
    );
    expect(tester.widget<Text>(find.text('Registered Name')).style?.color,
        TaxGstDashboardPalette.ink);
    for (final text in tester.widgetList<Text>(find.text('3%'))) {
      expect(text.style?.color, TaxGstDashboardPalette.ink);
    }
    for (final text in tester.widgetList<Text>(find.text('71131911'))) {
      expect(text.style?.color, TaxGstDashboardPalette.ink);
    }
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(700, 900);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('HSN usage menu is readable under the dark app theme',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData.dark(),
      home: Scaffold(
          body: Builder(
              builder: (context) => TextButton(
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) => TaxGstDialogTheme(
                          child: AlertDialog(
                        title: const Text('Add HSN / SAC Code'),
                        content: TaxGstUsageDropdown(
                          value: TaxGstStrings.hsnAppliesProductSale,
                          onChanged: (_) {},
                        ),
                      )),
                    ),
                    child: const Text('Open'),
                  ))),
    ));
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    final option = tester
        .widget<Text>(find.text(TaxGstStrings.hsnAppliesRepairService).last);
    expect(option.style?.color, TaxGstDashboardPalette.ink);
    final dropdown = tester.widget<DropdownButton<String>>(find.descendant(
      of: find.byType(DropdownButtonFormField<String>),
      matching: find.byType(DropdownButton<String>),
    ));
    expect(dropdown.dropdownColor, Colors.white);
    expect(tester.takeException(), isNull);
  });

  testWidgets('desktop GST and HSN cards have equal height', (tester) async {
    tester.view.physicalSize = const Size(1360, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: TaxGstEqualHeightCardPair(
            left: TaxGstRateCard(
              rates: [
                ...defaultGstSlabModels(),
                const GstSlabModel(category: 'Making Charges', rate: '3%'),
                const GstSlabModel(category: 'Repair Services', rate: '18%'),
              ],
              onAdd: () {},
              onEdit: (_) {},
              onDelete: (_) {},
            ),
            right: TaxGstHsnCard(
              codes: defaultHsnCodeModels(),
              onAdd: () {},
              onEdit: (_) {},
              onDelete: (_) {},
            ),
          ),
        ),
      ),
    ));

    expect(tester.getSize(find.byType(TaxGstRateCard)).height,
        tester.getSize(find.byType(TaxGstHsnCard)).height);
    expect(
        tester.getSize(find.byType(TaxGstRateCard)).height, greaterThan(250));
    expect(tester.takeException(), isNull);
  });
}
