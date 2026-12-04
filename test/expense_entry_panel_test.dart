import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/finance/stock_funding/data/stock_funding_repository.dart';
import 'package:lotus_erp/features/finance/expense/presentation/expense_payment_mode_selector.dart';
import 'package:lotus_erp/logic/finance/expense/expense_controller.dart';
import 'package:lotus_erp/models/finance/cash_book/cash_book_enums.dart';
import 'package:lotus_erp/repositories/finance/expense_repository.dart';
import 'package:lotus_erp/repositories/finance/bank_book_repository.dart';
import 'package:lotus_erp/ui/finance/expense/dashboard/expense_entry_panel.dart';
import 'package:lotus_erp/ui/shared/active_bank_account_picker.dart';

void main() {
  testWidgets('category dropdown follows the current entry type',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final controller = ExpenseController(repository: ExpenseRepository(db: db));
    addTearDown(controller.dispose);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListenableBuilder(
          listenable: controller,
          builder: (context, _) => SizedBox(
            width: 420,
            child: ExpenseEntryPanel(
              controller: controller,
              stockFundingRepository: StockFundingRepository(db: db),
            ),
          ),
        ),
      ),
    ));

    controller.setEntryCategory(ExpenseCategory.purchasePayment);
    await tester.pumpAndSettle();
    expect(find.text('Add Stock Payment'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<ExpenseCategory>), findsNothing);

    controller.setEntryCategory(ExpenseCategory.shopRent);
    await tester.pumpAndSettle();
    expect(find.text('Add Expense'), findsOneWidget);
    expect(
      tester
          .widget<DropdownButtonFormField<ExpenseCategory>>(
            find.byType(DropdownButtonFormField<ExpenseCategory>),
          )
          .initialValue,
      ExpenseCategory.shopRent,
    );

    controller.setEntryCategory(ExpenseCategory.girviGiven);
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<DropdownButtonFormField<ExpenseCategory>>(
            find.byType(DropdownButtonFormField<ExpenseCategory>),
          )
          .initialValue,
      isNull,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'personal Other and digital expense modes require a selected bank account',
      (tester) async {
    tester.view.physicalSize = const Size(800, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final db = AppDatabase.forTesting(NativeDatabase.memory());
    final bankAccountId = await db.into(db.bankAccounts).insert(
          BankAccountsCompanion.insert(
            accountName: 'Operating',
            bankName: 'SBI',
            accountNumber: 'EXPENSE-ACCOUNT-001',
          ),
        );
    final bankAccounts = await BankBookRepository(db: db).fetchAccounts();
    final controller = ExpenseController(repository: ExpenseRepository(db: db));
    addTearDown(controller.dispose);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 420,
            child: ExpenseEntryPanel(
              controller: controller,
              stockFundingRepository: StockFundingRepository(db: db),
              bankAccounts: bankAccounts,
            ),
          ),
        ),
      ),
    ));

    expect(find.byTooltip('Clear form'), findsNothing);
    expect(find.text('Card'), findsNothing);
    expect(find.text('Cheque'), findsNothing);
    expect(find.text('Paid To'), findsOneWidget);
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Pay From Bank Account *'), findsNothing);
    expect(
        tester
            .widget<ExpensePaymentModeSelector>(
                find.byType(ExpensePaymentModeSelector))
            .selected,
        PaymentMode.cash);

    await tester.tap(find.text('Personal'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<ExpenseCategory>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Other').last);
    await tester.pumpAndSettle();
    expect(controller.entryCategory, ExpenseCategory.ownerDrawing);
    expect(find.text('Specify category *'), findsOneWidget);

    controller.customLabelCtrl.text = 'Family Function';
    controller.amountCtrl.text = '150.50';
    await tester.ensureVisible(find.text('Save Expense'));
    await tester.tap(find.text('Save Expense'));
    await tester.pumpAndSettle();

    final personal = (await db.select(db.cashTransactions).get()).single;
    expect(personal.category, ExpenseCategory.ownerDrawing.dbValue);
    expect(personal.customLabel, 'Family Function');
    expect(personal.amount, 150.50);

    controller.amountCtrl.text = '240.25';
    await tester.tap(find.byKey(const ValueKey('expense-payment-upi')));
    await tester.pumpAndSettle();
    expect(find.text('Pay From Bank Account *'), findsOneWidget);
    expect(
        tester
            .widget<ExpensePaymentModeSelector>(
                find.byType(ExpensePaymentModeSelector))
            .selected,
        PaymentMode.upi);
    expect(find.byType(ActiveBankAccountPicker), findsOneWidget);
    await tester.ensureVisible(find.byType(DropdownButtonFormField<int>));
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('SBI').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save Expense'));
    await tester.tap(find.text('Save Expense'));
    await tester.pumpAndSettle();

    final bankEntry = (await db.select(db.bankTransactions).get()).single;
    expect(bankEntry.accountId, bankAccountId);
    expect(bankEntry.paymentMode, 'UPI');
    expect(bankEntry.amount, 240.25);
    expect((await db.select(db.cashTransactions).get()).length, 2);

    controller.amountCtrl.text = '100.00';
    await tester.tap(find.byKey(const ValueKey('expense-payment-bank')));
    await tester.pumpAndSettle();
    expect(find.text('Pay From Bank Account *'), findsOneWidget);
    expect(
        tester
            .widget<ExpensePaymentModeSelector>(
                find.byType(ExpensePaymentModeSelector))
            .selected,
        PaymentMode.bank);
    await tester.ensureVisible(find.byType(DropdownButtonFormField<int>));
    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('SBI').last);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Save Expense'));
    await tester.tap(find.text('Save Expense'));
    await tester.pumpAndSettle();
    final bankEntries = await db.select(db.bankTransactions).get();
    expect(bankEntries.length, 2);
    expect(bankEntries.last.accountId, bankAccountId);
    expect(bankEntries.last.paymentMode, 'NEFT');
    expect((await db.select(db.cashTransactions).get()).length, 3);

    await tester.tap(find.text('Stock Transfer'));
    await tester.pumpAndSettle();
    expect(find.byType(ActiveBankAccountPicker), findsNothing);
    expect(find.text('Card'), findsNothing);
    expect(find.text('Cheque'), findsNothing);
    expect(find.text('Cash'), findsWidgets);
    expect(find.text('UPI'), findsWidgets);
    expect(find.text('Bank Transfer'), findsWidgets);
    await tester.tap(find.byKey(const ValueKey('expense-payment-bank')));
    await tester.pumpAndSettle();
    expect(find.byType(ActiveBankAccountPicker), findsOneWidget);
    expect(
        tester
            .widget<ExpensePaymentModeSelector>(
                find.byType(ExpensePaymentModeSelector))
            .selected,
        PaymentMode.bank);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
