import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/ui/girvi/new_girvi/new_girvi_screen.dart';

void main() {
  testWidgets('UPI and Bank Transfer choose accounts while amounts are entered',
      (tester) async {
    final database = AppDatabase.forTesting(NativeDatabase.memory());
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
    });
    final upiBankId = await database.into(database.bankAccounts).insert(
          BankAccountsCompanion.insert(
            accountName: 'UPI Bank',
            bankName: 'Example Bank',
            accountNumber: '11116958',
          ),
        );
    final transferBankId = await database.into(database.bankAccounts).insert(
          BankAccountsCompanion.insert(
            accountName: 'Transfer Bank',
            bankName: 'Example Bank',
            accountNumber: '22225212',
          ),
        );

    tester.view.physicalSize = const Size(1440, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester
        .pumpWidget(MaterialApp(home: NewGirviScreen(database: database)));
    await tester.pump(const Duration(milliseconds: 900));

    const cashField = ValueKey('girvi-disbursement-cash');
    const upiField = ValueKey('girvi-disbursement-upi');
    const bankField = ValueKey('girvi-disbursement-bank-transfer');
    const upiPicker = ValueKey('girvi-bank-account-upi');
    const bankPicker = ValueKey('girvi-bank-account-bankTransfer');
    expect(
        find.byKey(const ValueKey('girvi-disbursement-cheque')), findsNothing);
    expect(find.byKey(upiPicker), findsNothing);
    expect(find.byKey(bankPicker), findsNothing);

    await tester.enterText(find.byKey(cashField), '200');
    await tester.pump();
    expect(find.byKey(upiPicker), findsNothing);
    expect(find.byKey(bankPicker), findsNothing);

    await tester.enterText(find.byKey(upiField), '500');
    await tester.pump(const Duration(milliseconds: 150));
    expect(find.byKey(upiPicker), findsOneWidget);
    expect(find.byKey(bankPicker), findsNothing);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -800));
    await tester.pump();
    await tester.tap(find.byKey(upiPicker));
    await tester.pump();
    await tester
        .tap(find.text('Example Bank · UPI Bank · xxxx xxxx 6958').last);
    await tester.pump();
    final selectedUpi =
        tester.widget<DropdownButton<int>>(find.byKey(upiPicker));
    expect(selectedUpi.value, upiBankId);
    expect(selectedUpi.dropdownColor, Colors.white);
    expect(selectedUpi.style?.color, const Color(0xFF0B1220));
    expect(
        find.text('Example Bank · UPI Bank · xxxx xxxx 6958'), findsOneWidget);

    await tester.enterText(find.byKey(bankField), '300');
    await tester.pump();
    expect(find.byKey(bankPicker), findsOneWidget);
    expect(tester.widget<DropdownButton<int>>(find.byKey(bankPicker)).value,
        isNull);
    await tester.tap(find.byKey(bankPicker));
    await tester.pump();
    await tester
        .tap(find.text('Example Bank · Transfer Bank · xxxx xxxx 5212').last);
    await tester.pump();
    expect(tester.widget<DropdownButton<int>>(find.byKey(bankPicker)).value,
        transferBankId);
    expect(tester.widget<DropdownButton<int>>(find.byKey(upiPicker)).value,
        upiBankId);
    expect(find.byType(SimpleDialog), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
