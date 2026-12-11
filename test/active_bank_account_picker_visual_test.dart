import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/models/finance/bank_book/bank_account_model.dart';
import 'package:lotus_erp/models/finance/bank_book/bank_book_enums.dart';
import 'package:lotus_erp/ui/shared/active_bank_account_picker.dart';
import 'package:lotus_erp/ui/shared/bank_account_selection_field.dart';

void main() {
  testWidgets('bank picker stays readable under the dark application theme',
      (tester) async {
    int? selectedId;
    final account = BankAccountModel(
      id: 7,
      accountName: 'Store Account',
      holderName: 'Anjali Jewellers',
      bankName: 'SBI',
      accountNumber: '12346958',
      accountNumberMasked: 'xxxx xxxx 6958',
      accountType: BankAccountType.current,
      openingBalance: 0,
      openingBalanceFormatted: 'Rs 0',
      activeSince: DateTime(2026),
      isActive: true,
      isPrimary: true,
      currentBalance: 0,
      currentBalanceFormatted: 'Rs 0',
      totalCredit: 0,
      totalDebit: 0,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              child: ActiveBankAccountPicker(
                selectedId: selectedId,
                onSelected: (id) => selectedId = id,
                accounts: [account],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    final field = find.byType(BankAccountSelectionField);
    final decorator = tester.widget<InputDecorator>(find.descendant(
      of: field,
      matching: find.byType(InputDecorator),
    ));
    expect(decorator.decoration.fillColor, Colors.white);
    final dropdown = tester.widget<DropdownButton<int>>(
      find.descendant(
        of: field,
        matching: find.byType(DropdownButton<int>),
      ),
    );
    expect(dropdown.dropdownColor, Colors.white);
    expect(dropdown.style?.color, BankAccountSelectionField.textColor);

    await tester.tap(find.byType(DropdownButton<int>));
    await tester.pump();
    expect(find.text('SBI · Anjali Jewellers · xxxx xxxx 6958').last,
        findsOneWidget);
    await tester.tap(find.text('SBI · Anjali Jewellers · xxxx xxxx 6958').last);
    await tester.pump();
    expect(selectedId, 7);
    expect(tester.takeException(), isNull);
  });
}
