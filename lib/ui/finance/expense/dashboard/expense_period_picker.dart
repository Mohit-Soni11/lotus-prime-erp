import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../models/finance/expense/expense_enums.dart';
import 'expense_dashboard_tokens.dart';

abstract final class ExpensePeriodPicker {
  static Future<DateTime?> show(
    BuildContext context, {
    required ExpenseViewMode mode,
    required DateTime selectedDate,
  }) {
    final today = DateUtils.dateOnly(DateTime.now());
    final initialDate = selectedDate.isAfter(today) ? today : selectedDate;
    if (mode == ExpenseViewMode.daily) {
      return showDatePicker(
        context: context,
        initialDate: initialDate,
        firstDate: DateTime(1),
        lastDate: today,
        helpText: 'Select expense date',
        initialDatePickerMode: DatePickerMode.day,
        builder: _pickerTheme,
      );
    }
    return showDialog<DateTime>(
      context: context,
      builder: (context) => _MonthYearDialog(
        mode: mode,
        selectedDate: initialDate,
        today: today,
      ),
    );
  }

  static Widget _pickerTheme(BuildContext context, Widget? child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: ExpenseDashboardTokens.gold,
            onPrimary: Colors.white,
            surface: ExpenseDashboardTokens.surface,
            onSurface: ExpenseDashboardTokens.ink,
          ),
        ),
        child: child!,
      );
}

class _MonthYearDialog extends StatefulWidget {
  const _MonthYearDialog({
    required this.mode,
    required this.selectedDate,
    required this.today,
  });

  final ExpenseViewMode mode;
  final DateTime selectedDate;
  final DateTime today;

  @override
  State<_MonthYearDialog> createState() => _MonthYearDialogState();
}

class _MonthYearDialogState extends State<_MonthYearDialog> {
  late int _year;
  late bool _choosingYear;

  @override
  void initState() {
    super.initState();
    _year = widget.selectedDate.year;
    _choosingYear = widget.mode == ExpenseViewMode.yearly;
  }

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: ExpenseDashboardTokens.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [
                  const Icon(
                    Icons.calendar_month_rounded,
                    color: ExpenseDashboardTokens.gold,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      _choosingYear ? 'Select Year' : 'Select Month',
                      style: ExpenseDashboardTokens.title(19),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close picker',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ]),
                const SizedBox(height: 12),
                if (_choosingYear)
                  SizedBox(
                    height: 310,
                    child: YearPicker(
                      firstDate: DateTime(1),
                      lastDate: widget.today,
                      selectedDate: DateTime(_year),
                      currentDate: widget.today,
                      onChanged: (date) {
                        if (widget.mode == ExpenseViewMode.yearly) {
                          Navigator.of(context).pop(DateTime(date.year));
                        } else {
                          setState(() {
                            _year = date.year;
                            _choosingYear = false;
                          });
                        }
                      },
                    ),
                  )
                else ...[
                  Tooltip(
                    message: 'Choose year',
                    child: OutlinedButton.icon(
                      key: const ValueKey('expense-select-year'),
                      onPressed: () => setState(() => _choosingYear = true),
                      icon: const Icon(Icons.calendar_today_outlined, size: 17),
                      label: Text('$_year',
                          style: ExpenseDashboardTokens.title(16)),
                    ),
                  ),
                  const SizedBox(height: 15),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: 12,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 2.5,
                    ),
                    itemBuilder: (context, index) {
                      final month = index + 1;
                      final selected = _year == widget.selectedDate.year &&
                          month == widget.selectedDate.month;
                      final future = _year == widget.today.year &&
                          month > widget.today.month;
                      return OutlinedButton(
                        key: ValueKey('expense-month-$month'),
                        onPressed: future
                            ? null
                            : () => Navigator.of(context)
                                .pop(DateTime(_year, month)),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: selected
                              ? ExpenseDashboardTokens.goldSoft
                              : ExpenseDashboardTokens.surface,
                          foregroundColor: ExpenseDashboardTokens.ink,
                          side: BorderSide(
                            color: selected
                                ? ExpenseDashboardTokens.gold
                                : ExpenseDashboardTokens.line,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          DateFormat.MMMM().format(DateTime(_year, month)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ExpenseDashboardTokens.body(12),
                        ),
                      );
                    },
                  ),
                ],
                const SizedBox(height: 12),
                Row(children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(widget.today),
                    child: Text(widget.mode == ExpenseViewMode.yearly
                        ? 'Current Year'
                        : 'Current Month'),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                ]),
              ],
            ),
          ),
        ),
      );
}
