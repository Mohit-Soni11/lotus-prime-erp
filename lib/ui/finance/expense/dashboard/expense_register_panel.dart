import 'package:lotus_erp/core/feedback/app_notice.dart';
import 'package:flutter/material.dart';

import '../../../../logic/finance/expense/expense_controller.dart';
import '../../../../models/finance/cash_book/cash_book_enums.dart';
import '../../../../models/finance/expense/expense_enums.dart';
import '../../../../models/finance/expense/expense_model.dart';
import 'expense_book_type.dart';
import 'expense_dashboard_tokens.dart';
import 'expense_type_filter_card.dart';

class ExpenseRegisterPanel extends StatefulWidget {
  const ExpenseRegisterPanel({
    super.key,
    required this.controller,
    required this.onQuickAdd,
    required this.selectedType,
    required this.onSelectedType,
  });

  final ExpenseController controller;
  final void Function(ExpenseCategory category, {String? customLabel})
      onQuickAdd;
  final ExpenseBookType? selectedType;
  final ValueChanged<ExpenseBookType?> onSelectedType;

  @override
  State<ExpenseRegisterPanel> createState() => _ExpenseRegisterPanelState();
}

class _ExpenseRegisterPanelState extends State<ExpenseRegisterPanel> {
  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    final all = controller.periodItems;
    final list = controller.groups.expand((group) => group.entries).where((e) {
      return widget.selectedType == null ||
          expenseBookTypeOf(e) == widget.selectedType;
    }).toList();
    switch (controller.sortOrder) {
      case ExpenseSortOrder.dateDesc:
        list.sort((a, b) => b.expenseDate.compareTo(a.expenseDate));
      case ExpenseSortOrder.dateAsc:
        list.sort((a, b) => a.expenseDate.compareTo(b.expenseDate));
      case ExpenseSortOrder.amountDesc:
        list.sort((a, b) => b.amount.compareTo(a.amount));
      case ExpenseSortOrder.amountAsc:
        list.sort((a, b) => a.amount.compareTo(b.amount));
    }

    return Column(children: [
      Container(
        padding: const EdgeInsets.all(18),
        decoration: ExpenseDashboardTokens.card(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Expense Overview — ${controller.headerLabel}',
                style: ExpenseDashboardTokens.title(17)),
            const SizedBox(height: 14),
            Row(children: [
              for (final type in ExpenseBookType.values) ...[
                Expanded(
                  child: ExpenseTypeFilterCard(
                    type: type,
                    amount: expenseBookTotal(all, type),
                    selected: widget.selectedType == type,
                    onTap: () => widget.onSelectedType(
                        widget.selectedType == type ? null : type),
                  ),
                ),
                if (type != ExpenseBookType.stock) const SizedBox(width: 10),
              ],
            ]),
            const Divider(height: 30, color: ExpenseDashboardTokens.line),
            Text('Quick Add', style: ExpenseDashboardTokens.title(14)),
            const SizedBox(height: 8),
            SizedBox(
              height: 72,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _quick(Icons.bolt_rounded, 'Electricity',
                      ExpenseCategory.electricity),
                  _quick(Icons.storefront_rounded, 'Shop Rent',
                      ExpenseCategory.shopRent),
                  _quick(Icons.groups_rounded, 'Staff Salary',
                      ExpenseCategory.staffSalary),
                  _quick(Icons.handyman_rounded, 'Maintenance',
                      ExpenseCategory.maintenance),
                  _quick(Icons.local_shipping_outlined, 'Transport',
                      ExpenseCategory.transport),
                  _quick(Icons.inventory_2_outlined, 'Packaging',
                      ExpenseCategory.otherExpense,
                      customLabel: 'Packaging'),
                  _quick(Icons.campaign_outlined, 'Advertising',
                      ExpenseCategory.advertising),
                  _quick(
                      Icons.add_rounded, 'Other', ExpenseCategory.otherExpense),
                ],
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Expanded(
        child: Container(
          decoration: ExpenseDashboardTokens.card(),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    controller: controller.searchCtrl,
                    style: ExpenseDashboardTokens.body(14),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: 'Search category, vendor or notes...',
                      hintStyle: ExpenseDashboardTokens.body(14),
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: controller.searchCtrl.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: 'Clear search',
                              onPressed: controller.searchCtrl.clear,
                              icon: const Icon(Icons.close_rounded),
                            ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                DropdownButton<ExpenseBookType?>(
                  value: widget.selectedType,
                  underline: const SizedBox.shrink(),
                  style: ExpenseDashboardTokens.body(13),
                  items: [
                    const DropdownMenuItem(
                        value: null, child: Text('All Expenses')),
                    for (final type in ExpenseBookType.values)
                      DropdownMenuItem(value: type, child: Text(type.label)),
                  ],
                  onChanged: widget.onSelectedType,
                ),
              ]),
            ),
            Expanded(
              child: controller.isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : controller.errorMessage != null
                      ? Center(child: Text(controller.errorMessage!))
                      : list.isEmpty
                          ? Center(
                              child: Text(
                                  widget.selectedType == null
                                      ? 'No expenses in this view'
                                      : 'No ${widget.selectedType!.label} expenses in this view',
                                  style: ExpenseDashboardTokens.body(14)))
                          : LayoutBuilder(builder: (context, constraints) {
                              return SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: SizedBox(
                                  width: constraints.maxWidth < 720
                                      ? 720
                                      : constraints.maxWidth,
                                  child: Column(children: [
                                    const _TableHeader(),
                                    Expanded(
                                      child: ListView.builder(
                                        itemCount: list.length,
                                        itemBuilder: (context, index) =>
                                            _ExpenseTableRow(
                                          index: index + 1,
                                          item: list[index],
                                          onView: () => _view(list[index]),
                                          onVoid: () => _void(list[index]),
                                        ),
                                      ),
                                    ),
                                  ]),
                                ),
                              );
                            }),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Showing ${list.length} of ${all.length} entries',
                    style: ExpenseDashboardTokens.body(13)),
              ),
            ),
          ]),
        ),
      ),
    ]);
  }

  Widget _quick(IconData icon, String label, ExpenseCategory category,
      {String? customLabel}) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: OutlinedButton(
        onPressed: () => widget.onQuickAdd(category, customLabel: customLabel),
        style: OutlinedButton.styleFrom(
          foregroundColor: ExpenseDashboardTokens.ink,
          side: const BorderSide(color: ExpenseDashboardTokens.line),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: ExpenseDashboardTokens.gold, size: 23),
          Text(label, style: ExpenseDashboardTokens.body(12)),
        ]),
      ),
    );
  }

  Future<void> _view(ExpenseModel item) async {
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(item.categoryLabel),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(item.expenseId),
            Text('${item.dateFormatted} · ${item.timeFormatted}'),
            Text('Amount: ${item.amountFormatted}'),
            Text('Payment: ${item.paymentMode.displayLabel}'),
            if (item.partyName?.isNotEmpty == true)
              Text('Vendor / Party: ${item.partyName}'),
            if (item.description?.isNotEmpty == true)
              Text('Notes: ${item.description}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  Future<void> _void(ExpenseModel item) async {
    if (item.isAutoGenerated) return;
    final reasonController = TextEditingController();
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Void expense'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${item.expenseId} · ${item.amountFormatted}'),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Reason (required)',
                border: OutlineInputBorder(),
              ),
            ),
          ]),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (reasonController.text.trim().isEmpty) return;
                final ok = await widget.controller
                    .voidExpense(item.id, reasonController.text);
                if (!dialogContext.mounted || !mounted) return;
                Navigator.pop(dialogContext);
                AppNoticeMessenger.of(context).showSnackBar(SnackBar(
                  content: Text(
                      ok ? 'Expense voided' : 'Could not void this expense'),
                ));
              },
              child: const Text('Void expense'),
            ),
          ],
        ),
      );
    } finally {
      reasonController.dispose();
    }
  }
}

class _TableHeader extends StatelessWidget {
  const _TableHeader();

  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0xFFF6F0E7),
        height: 40,
        child: const Row(children: [
          _Cell('#', width: 40),
          _Cell('Date', width: 100),
          _Cell('Category', flex: 2),
          _Cell('Type', width: 85),
          _Cell('Vendor / Party', flex: 2),
          _Cell('Amount (₹)', width: 110, right: true),
          _Cell('Payment', width: 85),
          _Cell('Action', width: 100),
        ]),
      );
}

class _ExpenseTableRow extends StatelessWidget {
  const _ExpenseTableRow({
    required this.index,
    required this.item,
    required this.onView,
    required this.onVoid,
  });

  final int index;
  final ExpenseModel item;
  final VoidCallback onView;
  final VoidCallback onVoid;

  @override
  Widget build(BuildContext context) {
    final type = expenseBookTypeOf(item);
    return Container(
      height: 48,
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: ExpenseDashboardTokens.line)),
      ),
      child: Row(children: [
        _Cell('$index', width: 40),
        _Cell(item.dateFormatted, width: 100),
        _Cell(item.categoryLabel, flex: 2),
        _Cell(type == ExpenseBookType.business ? 'Shop' : type.label,
            width: 85),
        _Cell(item.partyName ?? '—', flex: 2),
        _Cell(item.amountFormatted, width: 110, right: true, bold: true),
        _Cell(item.paymentMode.displayLabel, width: 85),
        SizedBox(
          width: 100,
          child: Row(children: [
            IconButton(
              tooltip: 'View expense',
              onPressed: onView,
              icon: const Icon(Icons.visibility_outlined, size: 17),
            ),
            if (!item.isAutoGenerated)
              IconButton(
                tooltip: 'Void expense',
                onPressed: onVoid,
                icon: const Icon(Icons.delete_outline_rounded,
                    size: 17, color: Colors.red),
              ),
          ]),
        ),
      ]),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.text,
      {this.width, this.flex, this.right = false, this.bold = false});

  final String text;
  final double? width;
  final int? flex;
  final bool right;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final child = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Align(
        alignment: right ? Alignment.centerRight : Alignment.centerLeft,
        child: Text(
          text,
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
          style: TextStyle(
            fontSize: 12,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w700,
            color: ExpenseDashboardTokens.ink,
          ),
        ),
      ),
    );
    return width != null
        ? SizedBox(width: width, child: child)
        : Expanded(flex: flex ?? 1, child: child);
  }
}
