import '../cash_book/cash_book_enums.dart';
import 'expense_model.dart';

enum ExpenseBookType { business, personal, stock }

extension ExpenseBookTypeLabel on ExpenseBookType {
  String get label => switch (this) {
        ExpenseBookType.business => 'Shop & Business',
        ExpenseBookType.personal => 'Personal',
        ExpenseBookType.stock => 'Stock Transfer',
      };
}

ExpenseBookType expenseBookTypeOf(ExpenseModel expense) =>
    expenseBookTypeForCategory(expense.category);

ExpenseBookType expenseBookTypeForCategory(ExpenseCategory category) {
  if (category == ExpenseCategory.purchasePayment) {
    return ExpenseBookType.stock;
  }
  return category.isPersonal
      ? ExpenseBookType.personal
      : ExpenseBookType.business;
}

double expenseBookTotal(
        Iterable<ExpenseModel> expenses, ExpenseBookType type) =>
    expenses
        .where((expense) => expenseBookTypeOf(expense) == type)
        .fold(0, (total, expense) => total + expense.amount);
