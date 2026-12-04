import 'package:flutter/material.dart';

import '../../../../logic/finance/expense/expense_available_balance_controller.dart';
import '../../../../logic/finance/expense/expense_controller.dart';
import '../../../../models/finance/cash_book/cash_book_enums.dart';
import '../../../../models/finance/expense/expense_enums.dart';
import 'expense_book_type.dart';
import 'expense_dashboard_tokens.dart';
import 'expense_category_master_panel.dart';
import 'expense_entry_panel.dart';
import 'expense_overview_rail.dart';
import 'expense_register_panel.dart';
import 'expense_report_panels.dart';
import 'expense_yearly_report_panel.dart';

enum ExpenseDashboardSection {
  entry('Expense Entry'),
  report('Expense Report'),
  monthly('Monthly Report'),
  yearly('Yearly Report'),
  categories('Category Master');

  const ExpenseDashboardSection(this.label);
  final String label;
}

class ExpenseDashboardBody extends StatefulWidget {
  const ExpenseDashboardBody({
    super.key,
    required this.controller,
    required this.openCompactEntry,
    this.balanceController,
  });

  final ExpenseController controller;
  final ExpenseAvailableBalanceController? balanceController;
  final VoidCallback openCompactEntry;

  @override
  State<ExpenseDashboardBody> createState() => ExpenseDashboardBodyState();
}

class ExpenseDashboardBodyState extends State<ExpenseDashboardBody> {
  final _entryKey = GlobalKey<ExpenseEntryPanelState>();
  ExpenseDashboardSection _section = ExpenseDashboardSection.entry;
  ExpenseBookType? _selectedType;
  ExpenseBookType? _reportScope;

  void _quickAdd(ExpenseCategory category, {String? customLabel}) {
    if (_entryKey.currentState == null) {
      widget.openCompactEntry();
    } else {
      _entryKey.currentState!
          .selectCategory(category, customLabel: customLabel);
    }
  }

  void _selectSection(ExpenseDashboardSection section) {
    if (section == ExpenseDashboardSection.monthly &&
        widget.controller.viewMode != ExpenseViewMode.monthly) {
      widget.controller.setViewMode(ExpenseViewMode.monthly);
    }
    if (section == ExpenseDashboardSection.yearly &&
        widget.controller.viewMode != ExpenseViewMode.yearly) {
      widget.controller.setViewMode(ExpenseViewMode.yearly);
    }
    setState(() => _section = section);
  }

  void _selectType(ExpenseBookType? type) {
    setState(() => _selectedType = type);
  }

  @override
  Widget build(BuildContext context) => Theme(
        data: ExpenseDashboardTokens.lightTheme(Theme.of(context)),
        child: DefaultTextStyle.merge(
          style: ExpenseDashboardTokens.body(14),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 1120;
              final railWidth = compact
                  ? 225.0
                  : constraints.maxWidth < 1450
                      ? 252.0
                      : 292.0;
              final formWidth = constraints.maxWidth < 1450 ? 345.0 : 420.0;
              return Container(
                color: ExpenseDashboardTokens.canvas,
                padding: const EdgeInsets.fromLTRB(10, 16, 10, 12),
                child: Column(children: [
                  Row(children: [
                    SizedBox(
                      width: railWidth,
                      child: ListenableBuilder(
                        listenable: widget.controller,
                        builder: (context, _) => _PeriodToggle(
                          controller: widget.controller,
                          lockedMode: switch (_section) {
                            ExpenseDashboardSection.monthly =>
                              ExpenseViewMode.monthly,
                            ExpenseDashboardSection.yearly =>
                              ExpenseViewMode.yearly,
                            _ => null,
                          },
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _SectionTabs(
                        selected: _section,
                        onSelected: _selectSection,
                      ),
                    ),
                  ]),
                  const SizedBox(height: 14),
                  Expanded(
                    child: ListenableBuilder(
                      listenable: widget.controller,
                      builder: (context, _) => widget.controller.errorMessage !=
                              null
                          ? _loadError()
                          : Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                  SizedBox(
                                    width: railWidth,
                                    child: ExpenseOverviewRail(
                                      controller: widget.controller,
                                      balanceController:
                                          widget.balanceController,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(child: _mainPanel()),
                                  if (!compact &&
                                      _section ==
                                          ExpenseDashboardSection.entry) ...[
                                    const SizedBox(width: 12),
                                    SizedBox(
                                      width: formWidth,
                                      child: ExpenseEntryPanel(
                                        key: _entryKey,
                                        controller: widget.controller,
                                      ),
                                    ),
                                  ],
                                ]),
                    ),
                  ),
                ]),
              );
            },
          ),
        ),
      );

  Widget _mainPanel() => switch (_section) {
        ExpenseDashboardSection.entry => ExpenseRegisterPanel(
            controller: widget.controller,
            onQuickAdd: _quickAdd,
            selectedType: _selectedType,
            onSelectedType: _selectType,
          ),
        ExpenseDashboardSection.report => ExpenseReportPanel(
            controller: widget.controller,
            scope: _reportScope,
            onScopeChanged: (scope) => setState(() => _reportScope = scope),
          ),
        ExpenseDashboardSection.monthly => ExpenseMonthlyReportPanel(
            controller: widget.controller,
            scope: _reportScope,
            onScopeChanged: (scope) => setState(() => _reportScope = scope),
          ),
        ExpenseDashboardSection.yearly => ExpenseYearlyReportPanel(
            controller: widget.controller,
            scope: _reportScope,
            onScopeChanged: (scope) => setState(() => _reportScope = scope),
          ),
        ExpenseDashboardSection.categories => ExpenseCategoryMasterPanel(
            controller: widget.controller,
            scope: _reportScope,
            onScopeChanged: (scope) => setState(() => _reportScope = scope),
          ),
      };

  Widget _loadError() => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded,
                size: 32, color: ExpenseDashboardTokens.ink),
            const SizedBox(height: 12),
            Text(widget.controller.errorMessage!,
                style: ExpenseDashboardTokens.title(16)),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: widget.controller.retry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Retry'),
            ),
          ],
        ),
      );
}

class _PeriodToggle extends StatelessWidget {
  const _PeriodToggle({required this.controller, this.lockedMode});

  final ExpenseController controller;
  final ExpenseViewMode? lockedMode;

  @override
  Widget build(BuildContext context) => Container(
        height: 40,
        padding: const EdgeInsets.all(3),
        decoration: ExpenseDashboardTokens.card(),
        child: Row(children: [
          for (final mode in ExpenseViewMode.values)
            Expanded(
              child: InkWell(
                onTap: lockedMode == null || lockedMode == mode
                    ? () => controller.setViewMode(mode)
                    : null,
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  key: ValueKey('expense-period-${mode.name}'),
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: controller.viewMode == mode
                        ? ExpenseDashboardTokens.gold
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    switch (mode) {
                      ExpenseViewMode.daily => 'Day',
                      ExpenseViewMode.monthly => 'Month',
                      ExpenseViewMode.yearly => 'Year',
                    },
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: controller.viewMode == mode
                          ? Colors.white
                          : ExpenseDashboardTokens.ink,
                    ),
                  ),
                ),
              ),
            ),
        ]),
      );
}

class _SectionTabs extends StatelessWidget {
  const _SectionTabs({required this.selected, required this.onSelected});

  final ExpenseDashboardSection selected;
  final ValueChanged<ExpenseDashboardSection> onSelected;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 40,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final section in ExpenseDashboardSection.values)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(section.label),
                  selected: selected == section,
                  onSelected: (_) => onSelected(section),
                  selectedColor: ExpenseDashboardTokens.gold,
                  backgroundColor: ExpenseDashboardTokens.surface,
                  labelStyle: TextStyle(
                    color: selected == section
                        ? Colors.white
                        : ExpenseDashboardTokens.ink,
                    fontWeight: FontWeight.w800,
                  ),
                  side: const BorderSide(color: ExpenseDashboardTokens.line),
                ),
              ),
          ],
        ),
      );
}
