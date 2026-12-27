import 'package:lotus_erp/ui/settings/settings_dashboard/data/settings_data.dart';
import 'dart:ui' show PointerDeviceKind;
import 'package:lotus_erp/ui/settings/settings_dashboard/settings_ui/settings_card.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/constants/app_routes.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/dashboard/shop_identity/data/shop_identity_repository.dart';
import 'package:lotus_erp/logic/dashboard/dashboard_sources.dart';
import 'package:lotus_erp/logic/dashboard/date_card/date_card_logic.dart';
import 'package:lotus_erp/models/live_rates/live_rates_model.dart';
import 'package:lotus_erp/theme/lotus_theme.dart';
import 'package:lotus_erp/ui/dashboard/dashboard_screen.dart';
import 'package:lotus_erp/ui/dashboard/dashboard_metric.dart';
import 'package:lotus_erp/theme/dashboard/dashboard_palette.dart';
import 'package:lotus_erp/ui/dashboard/cash_register_card.dart';
import 'package:lotus_erp/ui/dashboard/daily_counter_card.dart';
import 'package:lotus_erp/ui/dashboard/live_rates_card.dart';
import 'package:lotus_erp/ui/dashboard/payment_status_card.dart';
import 'package:lotus_erp/ui/dashboard/quick_actions_card.dart';
import 'package:lotus_erp/features/dashboard/shop_identity/presentation/shop_identity_card.dart';
import 'package:lotus_erp/ui/dashboard/workspace_search.dart';
import 'package:lotus_erp/ui/layout/sidebar/custom_sidebar.dart';
import 'package:lotus_erp/ui/settings/settings_dashboard/settings_screen.dart';
import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';

Widget workspace(Widget content,
        {bool animate = false,
        String active = AppRoutes.dashboardRoute,
        ValueChanged<String>? navigate}) =>
    MaterialApp(
      theme: LotusTheme.workspace,
      builder: (context, child) => LayoutBuilder(
          builder: (context, box) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                  size: box.biggest,
                  textScaler: const TextScaler.linear(1.18),
                  disableAnimations: !animate),
              child: child!)),
      home: Scaffold(
          body: LayoutBuilder(
              builder: (context, box) => Row(children: [
                    if (box.maxWidth >= 900)
                      CustomSidebar(
                          activePageRouteId: active,
                          onPageSelected: navigate ?? (_) {}),
                    Expanded(child: content),
                  ]))),
    );

void main() {
  test('dashboard labels remain legible on the tinted backgrounds', () {
    double contrast(Color text, Color fill) =>
        (fill.computeLuminance() + 0.05) / (text.computeLuminance() + 0.05);
    for (final tone in MetricTone.values) {
      expect(contrast(tone.ink, tone.tint), greaterThanOrEqualTo(4.5));
      expect(
          contrast(DashboardPalette.ink, tone.tint), greaterThanOrEqualTo(4.5));
    }
    expect(contrast(DashboardPalette.secondary, DashboardPalette.surface),
        greaterThanOrEqualTo(4.5));
  });

  testWidgets('minute clock updates once across midnight and stops on disposal',
      (tester) async {
    var now = DateTime(2026, 12, 31, 23, 59, 58);
    final clock = DateCardLogic(now: () => now);
    final values = <DateCardModel>[];
    var done = false;
    clock.timeStream.listen(values.add, onDone: () => done = true);
    clock.init();
    clock.init();
    await tester.pump(const Duration(seconds: 1));
    expect(values.single.time, '11:59 PM');
    now = DateTime(2027, 1, 1);
    await tester.pump(const Duration(seconds: 1));
    expect(values.last.date, '01 Jan 2027');
    expect(values.last.time, '12:00 AM');
    await tester.pump(const Duration(seconds: 59));
    expect(values, hasLength(2));
    clock.dispose();
    await tester.pump(const Duration(minutes: 1));
    expect(values, hasLength(2));
    expect(done, isTrue);
  });

  testWidgets('drawer closes after opening an entry on a narrow screen',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final scaffold = GlobalKey<ScaffoldState>();
    String? route;
    await tester.pumpWidget(MaterialApp(
        theme: LotusTheme.workspace,
        home: Scaffold(
          key: scaffold,
          drawer: Drawer(
              child: CustomSidebar(
                  drawer: true,
                  activePageRouteId: AppRoutes.dashboardRoute,
                  onPageSelected: (v) => route = v)),
        )));
    scaffold.currentState!.openDrawer();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sales'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Invoice Center'));
    await tester.pumpAndSettle();
    expect(route, AppRoutes.invoiceCenterRoute);
    expect(scaffold.currentState!.isDrawerOpen, isFalse);
  });

  testWidgets(
      'settings search filters the catalog and keeps navigation accessible',
      (tester) async {
    String? route;
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(1366, 850));
    await tester.pumpWidget(workspace(
        SettingsScreen(onNavigate: (v) => route = v),
        active: AppRoutes.settingsRoute,
        navigate: (v) => route = v));
    await tester.pumpAndSettle();
    final items = find.byType(SettingsCard);
    expect(items, findsNWidgets(SettingsData.items.length));
    final backup = find.byKey(const ValueKey(AppRoutes.backupRestoreRoute));
    expect(find.byKey(const ValueKey('storage_maintenance')), findsOneWidget);
    final expandedWidth = tester.getSize(items.first).width;
    await tester.tap(find.byTooltip('Collapse sidebar'));
    await tester.pumpAndSettle();
    expect(tester.getSize(items.first).width, greaterThan(expandedWidth));
    expect(tester.getRect(backup).left,
        closeTo(tester.getRect(items.first).left, 0.01));
    expect(tester.getSize(items.last).width,
        closeTo(tester.getSize(items.first).width, 0.01));
    await tester.tap(find.byTooltip('Sales'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Invoice Center'));
    await tester.pumpAndSettle();
    expect(route, AppRoutes.invoiceCenterRoute);
    for (final w in [1024.0, 600.0, 360.0, 320.0]) {
      await tester.binding.setSurfaceSize(Size(w, 720));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    final field = find.byType(TextField);
    await tester.enterText(field, 'not a setting');
    await tester.pumpAndSettle();
    expect(find.text('No matching settings'), findsOneWidget);
    await tester.tap(find.text('Show all settings'));
    await tester.pumpAndSettle();
    await tester.enterText(field, 'maintenance');
    await tester.pumpAndSettle();
    expect(find.text('Storage & Maintenance'), findsOneWidget);
    expect(items, findsOneWidget);
    await tester.enterText(field, 'print templates');
    await tester.pumpAndSettle();
    expect(find.text('Metal Rate Master'), findsNothing);
    await tester.tap(find.text('Print Templates'));
    expect(route, AppRoutes.printTemplatesRoute);
  });
  testWidgets('module title and back action fit small windows', (tester) async {
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.binding.setSurfaceSize(const Size(320, 440));
    var back = false;
    await tester.pumpWidget(workspace(Scaffold(
        appBar: LotusModuleAppBar(
            onBack: () => back = true,
            title: 'CUSTOMER METAL PURCHASE',
            icon: Icons.receipt_long))));
    await tester.tap(find.byTooltip('Back'));
    expect(back, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('dashboard adapts to sidebar and window size and opens search',
      (tester) async {
    final db = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await db.customSelect('SELECT 1').get();
    final sources = DashboardSources(
        database: db,
        identity: ShopIdentityRepository(
            payloadLoader: () async => {
                  'basic_info': {
                    'brand_display_name': 'Lotus Jewellers',
                    'owner_name': 'R. Kumar',
                    'shop_phone': '9000000001'
                  },
                  'address': {'city': 'Patna', 'state': 'Bihar'},
                }),
        rates: Stream.value(LiveRatesModel(
            state: LiveRateState.available,
            oldGoldBuy: '1,48,000',
            oldSilverBuy: '2,55,000',
            rateDate: DateTime.now(),
            source: 'Manual Rate Master',
            goldRates: const [
              LiveMetalRate(
                  purity: '24K', perGram: '15,200', perBaseUnit: '1,52,000'),
              LiveMetalRate(
                  purity: '22K', perGram: '13,923', perBaseUnit: '1,39,230'),
              LiveMetalRate(
                  purity: '18K', perGram: '11,400', perBaseUnit: '1,14,000'),
            ],
            silverRates: const [
              LiveMetalRate(
                  purity: '999', perGram: '265', perBaseUnit: '2,65,000'),
              LiveMetalRate(
                  purity: '925', perGram: '245.13', perBaseUnit: '2,45,130'),
              LiveMetalRate(
                  purity: '800', perGram: '212', perBaseUnit: '2,12,000'),
            ])));
    String? route;
    await tester.binding.setSurfaceSize(const Size(1440, 940));
    await tester.pumpWidget(workspace(
        animate: true,
        DashboardScreen(
            sources: sources,
            onNavigate: (v) => route = v,
            onOpenCustomer: (_) {},
            onOpenInvoice: (_, __) {})));
    Future<void> settle() async {
      for (var i = 0; i < 12; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await settle();
    void checkColumns() {
      final cards = find.byType(DashboardMetric);
      expect(cards, findsNWidgets(4));
      expect(tester.widgetList<DashboardMetric>(cards).map((e) => e.tone),
          MetricTone.values);
      final profile = tester.getRect(find.byType(ShopIdentityCard));
      final rates = tester.getRect(find.byType(LiveRatesCard));
      final counter = tester.getRect(find.byType(DailyCounterCard));
      final cash = tester.getRect(find.byType(CashRegisterCard));
      final actions = tester.getRect(find.byType(QuickActionsCard));
      final payments = tester.getRect(find.byType(PaymentStatusCard));
      for (var i = 0; i < 4; i++) {
        final card = tester.getRect(cards.at(i));
        expect(card.top, closeTo(profile.top, 0.01));
        expect(card.right, lessThan(profile.left));
        expect(card.bottom, lessThan(rates.top));
      }
      expect(tester.getRect(cards.last).right, closeTo(rates.right, 0.01));
      expect(cash.left, closeTo(rates.left, 0.01));
      expect(cash.top, greaterThan(counter.bottom));
      expect(profile.bottom, lessThan(actions.top));
      expect(actions.bottom, lessThan(payments.top));
      expect(payments.left, closeTo(profile.left, 0.01));
      expect(actions.top, closeTo(rates.top, .01));
      expect(actions.bottom, closeTo(rates.bottom, .01));
      expect(payments.top, closeTo(counter.top, .01));
      expect(payments.bottom, lessThanOrEqualTo(cash.bottom + .01));
      final area = tester.getRect(find.byType(DashboardScreen));
      expect(profile.right, greaterThanOrEqualTo(area.right - 25));
      expect(rates.left, lessThanOrEqualTo(area.left + 25));
    }

    checkColumns();
    final account =
        find.bySemanticsLabel(RegExp('Account menu, R. Kumar, Owner'));
    expect(account, findsOneWidget);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(account));
    await settle();
    expect(
        find.byType(Tooltip).evaluate().where((e) =>
            (e.widget as Tooltip).message?.contains('user.name') ?? false),
        isEmpty);
    await tester.tap(account);
    await settle();
    expect(find.text('Logout'), findsOneWidget);
    expect(find.byType(PopupMenuItem<String>), findsOneWidget);
    expect(find.byType(PopupMenuDivider), findsNothing);
    expect(tester.getTopLeft(find.text('Logout')).dy,
        greaterThan(tester.getBottomRight(account).dy));
    expect(find.text('Company cloud sync'), findsNothing);
    expect(find.text('Transfer billing and sign out'), findsNothing);
    expect(find.text('Windows Hello offline access'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle();
    await mouse.removePointer();
    await tester.tap(find.byTooltip('Collapse sidebar'));
    for (var frame = 0; frame < 12; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
      checkColumns();
    }
    await settle();
    checkColumns();
    await tester.binding.setSurfaceSize(const Size(1920, 1080));
    await settle();
    checkColumns();
    await tester.tap(find.text('View Purchase Rates'));
    await settle();
    checkColumns();
    await tester.tap(find.text('Hide Purchase Rates'));
    await settle();
    await tester.tap(find.byTooltip('Expand sidebar'));
    await settle();
    checkColumns();
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await settle();
    expect(find.byType(WorkspaceSearch), findsOneWidget);
    await tester.tap(find.byTooltip('Close search'));
    await settle();
    for (final width in [
      1920.0,
      1366.0,
      1280.0,
      1152.0,
      1024.0,
      900.0,
      768.0,
      480.0,
      360.0,
      320.0
    ]) {
      await tester.binding.setSurfaceSize(Size(width, 850));
      await settle();
      if (width >= 1152) checkColumns();
      expect(tester.takeException(), isNull, reason: 'at width $width');
    }
    await tester.tap(find.text('Total Invoices'));
    expect(route, AppRoutes.invoiceCenterRoute);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 250));
    final closed = db.close();
    await tester.pump(const Duration(seconds: 1));
    await closed;
  });
}
