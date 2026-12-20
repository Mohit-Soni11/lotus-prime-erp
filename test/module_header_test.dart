import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/theme/lotus_tokens.dart';
import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';
import 'package:lotus_erp/ui/shared/system_status_badge.dart';
import 'package:lotus_erp/ui/sales_orders/sales_pos/pos_app_bar.dart';
import 'package:lotus_erp/ui/purchase_orders/purchase_entry/purchase_entry_app_bar.dart';
import 'package:lotus_erp/ui/booking_advance/booking_advance_app_bar.dart';
import 'package:lotus_erp/ui/girvi/new_girvi/new_girvi_app_bar.dart';
import 'package:lotus_erp/ui/settings/metal_rate/metal_rate_app_bar.dart';
import 'package:lotus_erp/ui/finance/expense/expense_app_bar.dart';

void main() {
  const dot = ValueKey('system-online-dot');
  testWidgets(
      'module headers share one back button, icon, title and green status in order',
      (tester) async {
    var taps = 0;
    void back() => taps++;
    for (final bar in <PreferredSizeWidget>[
      PosAppBar(title: 'New Sales', onBack: back),
      PurchaseEntryAppBar(onBack: back),
      BookingAdvanceAppBar(onBack: back),
      NewGirviAppBar(onBack: back),
      MetalRateAppBar(screenTitle: 'Metal Rate Master', onBack: back),
      ExpenseAppBar(onBack: back)
    ]) {
      await tester.pumpWidget(MaterialApp(home: Scaffold(appBar: bar)));
      final common =
          tester.widget<LotusModuleAppBar>(find.byType(LotusModuleAppBar));
      if (bar is PosAppBar) expect(common.title, 'NEW SALES');
      expect(bar.preferredSize.height, LotusLayout.header);
      expect(find.byType(Text), findsNWidgets(2));
      final order = [
        find.byTooltip('Back'),
        find.byIcon(common.icon),
        find.text(common.title),
        find.byKey(dot),
        find.text('SYSTEM ONLINE')
      ];
      for (var i = 1; i < order.length; i++) {
        expect(tester.getCenter(order[i]).dx,
            greaterThan(tester.getCenter(order[i - 1]).dx));
      }
      await tester.tap(order.first);
      await tester.pump();
    }
    expect(taps, 6);
  });
  testWidgets('online pulse respects reduced motion and actual data status',
      (tester) async {
    Future<void> show(SystemStatus status, {bool reduced = false}) =>
        tester.pumpWidget(MaterialApp(
            home: MediaQuery(
                data: MediaQueryData(disableAnimations: reduced),
                child: Scaffold(
                    appBar: LotusModuleAppBar(
                        title: 'Example',
                        icon: Icons.receipt,
                        onBack: () {},
                        status: status)))));
    double opacity() => tester.widget<AnimatedOpacity>(find.byKey(dot)).opacity;
    await show(SystemStatus.online);
    expect(opacity(), 1);
    await tester.pump(const Duration(milliseconds: 950));
    expect(opacity(), lessThan(1));
    await tester.pump(const Duration(milliseconds: 950));
    expect(opacity(), 1);
    await show(SystemStatus.online, reduced: true);
    await tester.pump(const Duration(milliseconds: 950));
    expect(opacity(), 1);
    for (final state in [SystemStatus.loading, SystemStatus.unavailable]) {
      await show(state);
      expect(find.byKey(dot), findsNothing);
      expect(find.text('SYSTEM ONLINE'), findsNothing);
      expect(
          find.text(state == SystemStatus.loading
              ? 'LOADING DATA'
              : 'DATA UNAVAILABLE'),
          findsOneWidget);
    }
  });
}
