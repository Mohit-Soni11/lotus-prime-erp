import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/logic/report/day_book/day_book_controller.dart';
import 'package:lotus_erp/models/finance/expense/expense_draft.dart';
import 'package:lotus_erp/models/finance/cash_book/cash_book_enums.dart';
import 'package:lotus_erp/models/reports/day_book/day_book_balance_verification.dart';
import 'package:lotus_erp/models/reports/day_book/day_book_models.dart';
import 'package:lotus_erp/models/reports/day_book/day_book_money_flow.dart';
import 'package:lotus_erp/models/reports/day_book/day_book_owned_stock_position.dart';
import 'package:lotus_erp/ui/report/day_book/day_book_balance_dialog.dart';
import 'package:lotus_erp/ui/report/day_book/day_book_eod_dialog.dart';
import 'package:lotus_erp/ui/report/day_book/day_book_income_dialog.dart';
import 'package:lotus_erp/ui/report/day_book/day_book_form_frame.dart';

void main() {
  for (final balance in [true, false]) {
    testWidgets(
        '${balance ? 'Verification' : 'Closing'} opens as a full-window workspace and Back returns',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(1280, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final controller = _EmptyClosingController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(MaterialApp(
          home: Scaffold(
              body: Builder(
        builder: (context) => TextButton(
          child: const Text('Open full form'),
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (_) => balance
                ? DayBookBalanceDialog(
                    fullScreen: true,
                    date: DateTime(2026, 11, 21),
                    expectedCash: 100,
                    expectedBank: 0,
                    onSave: (
                            {required actualCash,
                            required actualBank,
                            cashExpenseCategory,
                            cashReason,
                            bankReason,
                            bankAccountId}) =>
                        throw StateError('Not saving in this layout test'),
                  )
                : DayBookEodDialog(ctrl: controller, fullScreen: true),
          )),
        ),
      ))));
      await tester.tap(find.text('Open full form'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      final workspace = find.descendant(
          of: find.byType(DayBookFormFrame), matching: find.byType(Scaffold));
      expect(tester.getSize(workspace), const Size(1280, 800));
      if (!balance) {
        expect(find.text('Day Closing · 11 Nov 2026'), findsOneWidget);
      }
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Open full form'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('closing shows recorded metal weights at narrow width',
      (tester) async {
    final controller = _MetalClosingController();
    addTearDown(controller.dispose);
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showDialog<ExpenseDraft>(
              context: context,
              builder: (_) => DayBookEodDialog(ctrl: controller),
            ),
            child: const Text('Open closing'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Open closing'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Recorded Metal Closing'));
    expect(find.text('Closing Gold'), findsOneWidget);
    expect(find.text('1.000123 kg'), findsOneWidget);
    expect(find.text('Closing Silver'), findsOneWidget);
    expect(find.text('825.750 g'), findsOneWidget);
    expect(find.text('Count Owned Metal Stock'), findsNothing);
    expect(tester.takeException(), isNull);
  });
  testWidgets('cash and bank shortages open the matching expense draft',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1280, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = _ShortageClosingController();
    addTearDown(controller.dispose);
    ExpenseDraft? selected;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () async {
              selected = await Navigator.of(context).push<ExpenseDraft>(
                MaterialPageRoute(
                  builder: (_) => DayBookEodDialog(
                    ctrl: controller,
                    fullScreen: true,
                  ),
                ),
              );
            },
            child: const Text('Open closing'),
          ),
        ),
      ),
    ));

    for (final mode in [PaymentMode.bank, PaymentMode.cash]) {
      await tester.tap(find.text('Open closing'));
      await tester.pumpAndSettle();
      if (mode == PaymentMode.bank) {
        expect(find.text('Cash Shortage'), findsOneWidget);
        expect(find.text('Bank Shortage'), findsNothing);
        await tester
            .ensureVisible(find.byKey(const ValueKey('day-closing-bank')));
        await tester.enterText(
            find.byKey(const ValueKey('day-closing-bank')), '170');
        await tester.pump();
        await tester.tap(find.byTooltip('Back'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Open closing'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<TextField>(find.byKey(const ValueKey('day-closing-bank')))
              .controller!
              .text,
          '170',
        );
        await tester.enterText(find.byType(TextField).at(2), '3');
        await tester.pump();
        expect(controller.closingBankCtrl.text, '170');
        await tester.enterText(find.byType(TextField).at(2), '4');
        await tester.pump();
      }
      await tester.pump();
      expect(find.text('Cash Shortage'), findsOneWidget);
      expect(find.text('Bank Shortage'), findsOneWidget);
      await tester.tap(find
          .text(mode == PaymentMode.bank ? 'Bank Shortage' : 'Cash Shortage'));
      await tester.pumpAndSettle();
      expect(selected?.paymentMode, mode);
      expect(selected?.amount, mode == PaymentMode.bank ? 30 : 20);
      expect(selected?.date, controller.selectedDate);
      expect(tester.takeException(), isNull);
    }

    await tester.tap(find.text('Open closing'));
    await tester.pumpAndSettle();
    expect(find.text('Cash Shortage'), findsOneWidget);
    await tester.tap(find.text('Reset Entries'));
    await tester.pump();
    expect(controller.closingBankCtrl.text, isEmpty);
    expect(controller.physicalCashAmount, 0);
    expect(controller.closingCashCountEntered, isFalse);
    expect(find.text('Cash Shortage'), findsNothing);
  });
  testWidgets('Daily Closing shows balances without an opening gate',
      (tester) async {
    final controller = _UnverifiedClosingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
            builder: (context) => ElevatedButton(
                  onPressed: () => showDialog<ExpenseDraft>(
                    context: context,
                    builder: (_) => DayBookEodDialog(ctrl: controller),
                  ),
                  child: const Text('Open closing'),
                )),
      ),
    ));

    await tester.tap(find.text('Open closing'));
    await tester.pumpAndSettle();
    expect(
        find.text('Recorded Closing Balances · 11 Nov 2026'), findsOneWidget);
    expect(find.text('Recorded Cash'), findsOneWidget);
    expect(find.text('Recorded Bank'), findsOneWidget);
    expect(find.textContaining('Verify opening cash and bank'), findsNothing);
    expect(find.text('Verify Opening Balance'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Daily Closing Back and close dismiss the typed dialog',
      (tester) async {
    final controller = _EmptyClosingController();
    addTearDown(controller.dispose);
    ExpenseDraft? result;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
            builder: (context) => ElevatedButton(
                  onPressed: () async {
                    result = await showDialog<ExpenseDraft>(
                      context: context,
                      builder: (_) => DayBookEodDialog(ctrl: controller),
                    );
                  },
                  child: const Text('Open closing'),
                )),
      ),
    ));

    await tester.tap(find.text('Open closing'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel'), findsNothing);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(DayBookEodDialog), findsNothing);
    expect(result, isNull);

    await tester.tap(find.text('Open closing'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(DayBookEodDialog), findsNothing);
    expect(result, isNull);
  });

  testWidgets('Add Cash Income cancel and close dismiss the dialog',
      (tester) async {
    bool? result;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
            builder: (context) => ElevatedButton(
                  onPressed: () async {
                    result = await showDialog<bool>(
                      context: context,
                      builder: (_) => DayBookIncomeDialog(
                        date: DateTime(2026, 11, 11),
                        bankAccounts: const [],
                        onSave: ({
                          required amount,
                          required category,
                          required paymentMode,
                          bankAccountId,
                          customLabel,
                        }) async =>
                            false,
                      ),
                    );
                  },
                  child: const Text('Open income'),
                )),
      ),
    ));

    await tester.tap(find.text('Open income'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Cancel'));
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(DayBookIncomeDialog), findsNothing);
    expect(result, isFalse);

    await tester.tap(find.text('Open income'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(DayBookIncomeDialog), findsNothing);
    expect(result, isFalse);
  });

  testWidgets('Daily Balance cancel and close dismiss the typed dialog',
      (tester) async {
    DayBookBalanceDialogResult? result;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(builder: (context) {
          return ElevatedButton(
            onPressed: () async {
              result = await showDialog<DayBookBalanceDialogResult>(
                context: context,
                builder: (_) => DayBookBalanceDialog(
                  date: DateTime(2026, 11, 11),
                  expectedCash: 100,
                  expectedBank: 0,
                  onSave: ({
                    required actualCash,
                    required actualBank,
                    cashExpenseCategory,
                    cashReason,
                    bankReason,
                    bankAccountId,
                  }) =>
                      throw StateError('Saving is not part of this test.'),
                ),
              );
            },
            child: const Text('Open verification'),
          );
        }),
      ),
    ));

    await tester.tap(find.text('Open verification'));
    await tester.pumpAndSettle();
    expect(find.byType(DayBookBalanceDialog), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(DayBookBalanceDialog), findsNothing);
    expect(result, isNull);

    await tester.tap(find.text('Open verification'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(DayBookBalanceDialog), findsNothing);
    expect(result, isNull);
  });
}

class _EmptyClosingController extends ChangeNotifier
    implements DayBookController {
  @override
  final TextEditingController closingBankCtrl = TextEditingController();
  @override
  bool closingCashCountEntered = false;
  @override
  bool closingZeroCashConfirmed = false;

  @override
  void markClosingCashCountEntered() {
    closingCashCountEntered = true;
    notifyListeners();
  }

  @override
  void setClosingZeroCashConfirmed(bool value) {
    closingZeroCashConfirmed = value;
    notifyListeners();
  }

  @override
  void resetClosingDraft() {
    closingCashCountEntered = false;
    closingZeroCashConfirmed = false;
    closingBankCtrl.clear();
    notifyListeners();
  }

  @override
  DateTime get selectedDate => DateTime(2026, 11, 11);

  @override
  DayBookSummary? get summary => null;

  @override
  DayBookBalanceVerification? get balanceVerification => null;

  @override
  double get physicalCashAmount => 0;

  @override
  bool get isCashMatched => false;

  @override
  bool get isMetalPositionVerified => false;

  @override
  bool get isRecordedMetalPositionConsistent => false;

  @override
  bool get isCustodyPositionVerified => false;

  @override
  void dispose() {
    closingBankCtrl.dispose();
    super.dispose();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _UnverifiedClosingController extends _EmptyClosingController {
  @override
  DayBookSummary get summary => DayBookSummary(
        date: selectedDate,
        moneyFlow: DayBookMoneyFlow(
          openingCash: 500,
          openingBank: 200,
          entries: const [],
        ),
      );

  final _denomination = DenominationCount();
  final _counts = List.generate(7, (_) => TextEditingController(text: '0'));

  @override
  DenominationCount get denomination => _denomination;
  @override
  TextEditingController get denom500Ctrl => _counts[0];
  @override
  TextEditingController get denom200Ctrl => _counts[1];
  @override
  TextEditingController get denom100Ctrl => _counts[2];
  @override
  TextEditingController get denom50Ctrl => _counts[3];
  @override
  TextEditingController get denom20Ctrl => _counts[4];
  @override
  TextEditingController get denom10Ctrl => _counts[5];
  @override
  TextEditingController get denomCoinsCtrl => _counts[6];

  @override
  void dispose() {
    for (final controller in _counts) {
      controller.dispose();
    }
    super.dispose();
  }
}

class _MetalClosingController extends _UnverifiedClosingController {
  @override
  DayBookSummary get summary => DayBookSummary(
        date: selectedDate,
        moneyFlow: DayBookMoneyFlow(
          openingCash: 500,
          openingBank: 200,
          entries: const [],
        ),
        ownedStockPosition: const DayBookOwnedStockPosition(
          gold: DayBookOwnedMetalPosition(
            openingGrams: 1000.123,
            inwardGrams: 0,
            soldGrams: 0,
            otherOutGrams: 0,
            closingGrams: 1000.123,
            isConsistent: true,
          ),
          silver: DayBookOwnedMetalPosition(
            openingGrams: 825.75,
            inwardGrams: 0,
            soldGrams: 0,
            otherOutGrams: 0,
            closingGrams: 825.75,
            isConsistent: true,
          ),
        ),
      );

  @override
  bool get isRecordedMetalPositionConsistent => true;
}

class _ShortageClosingController extends _UnverifiedClosingController {
  _ShortageClosingController() {
    denom100Ctrl.text = '4';
    denom20Ctrl.text = '4';
    closingCashCountEntered = true;
  }

  @override
  DayBookSummary get summary => DayBookSummary(
        date: selectedDate,
        moneyFlow: DayBookMoneyFlow(
          openingCash: 500,
          openingBank: 200,
          entries: const [],
        ),
      );

  @override
  DenominationCount get denomination => DenominationCount(
        note100: int.tryParse(denom100Ctrl.text) ?? 0,
        note20: int.tryParse(denom20Ctrl.text) ?? 0,
      );

  @override
  double get physicalCashAmount => denomination.physicalTotal;

  @override
  void resetClosingDraft() {
    for (final controller in [
      denom500Ctrl,
      denom200Ctrl,
      denom100Ctrl,
      denom50Ctrl,
      denom20Ctrl,
      denom10Ctrl,
      denomCoinsCtrl,
    ]) {
      controller.text = '0';
    }
    super.resetClosingDraft();
  }
}
