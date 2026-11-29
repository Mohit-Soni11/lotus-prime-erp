import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:lotus_erp/features/finance/stock_funding/presentation/stock_funding_form.dart';

import '../../../../logic/finance/expense/expense_controller.dart';
import '../../../../models/finance/cash_book/cash_book_enums.dart';
import 'expense_book_type.dart';
import 'expense_dashboard_tokens.dart';

class ExpenseEntryPanel extends StatefulWidget {
  const ExpenseEntryPanel({
    super.key,
    required this.controller,
    this.onSaved,
  });

  final ExpenseController controller;
  final VoidCallback? onSaved;

  @override
  State<ExpenseEntryPanel> createState() => ExpenseEntryPanelState();
}

class ExpenseEntryPanelState extends State<ExpenseEntryPanel> {
  final _formKey = GlobalKey<FormState>();
  final _amountFocus = FocusNode();
  ExpenseBookType _type = ExpenseBookType.business;

  @override
  void dispose() {
    _amountFocus.dispose();
    super.dispose();
  }

  void focusAmount() => _amountFocus.requestFocus();

  void selectCategory(ExpenseCategory category, {String? customLabel}) {
    setState(() {
      _type = category == ExpenseCategory.purchasePayment
          ? ExpenseBookType.stock
          : category.isPersonal
              ? ExpenseBookType.personal
              : ExpenseBookType.business;
      widget.controller.setEntryCategory(category);
      widget.controller.customLabelCtrl.text = customLabel ?? '';
    });
    focusAmount();
  }

  void _selectType(ExpenseBookType type) {
    setState(() {
      _type = type;
      widget.controller.setEntryCategory(switch (type) {
        ExpenseBookType.business => ExpenseCategory.shopRent,
        ExpenseBookType.personal => ExpenseCategory.personalHousehold,
        ExpenseBookType.stock => ExpenseCategory.purchasePayment,
      });
    });
  }

  List<ExpenseCategory> get _categories => switch (_type) {
        ExpenseBookType.business => ExpenseCategory.values
            .where((category) =>
                !category.isPersonal &&
                category != ExpenseCategory.purchasePayment &&
                category != ExpenseCategory.girviGiven)
            .toList(),
        ExpenseBookType.personal => ExpenseCategory.values
            .where((category) => category.isPersonal)
            .toList(),
        ExpenseBookType.stock => [ExpenseCategory.purchasePayment],
      };

  Future<void> _save() async {
    if (_type == ExpenseBookType.stock) return;
    if (!_formKey.currentState!.validate()) return;
    final ok = await widget.controller.saveExpense();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? 'Expense saved' : 'Could not save expense'),
    ));
    if (!ok) return;
    widget.controller.resetEntryForm();
    setState(() => _type = ExpenseBookType.business);
    widget.onSaved?.call();
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return Container(
      decoration: ExpenseDashboardTokens.card(),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(children: [
                const CircleAvatar(
                  radius: 19,
                  backgroundColor: ExpenseDashboardTokens.goldSoft,
                  child: Icon(Icons.add_rounded,
                      color: ExpenseDashboardTokens.gold),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                      _type == ExpenseBookType.stock
                          ? 'Add Stock Payment'
                          : 'Add Expense',
                      style: ExpenseDashboardTokens.title(18)),
                ),
                IconButton(
                  tooltip: 'Clear form',
                  onPressed: () {
                    controller.resetEntryForm();
                    setState(() => _type = ExpenseBookType.business);
                  },
                  icon: const Icon(Icons.close_rounded),
                ),
              ]),
              const SizedBox(height: 18),
              const _FieldTitle('Expense Type *'),
              const SizedBox(height: 7),
              Row(children: [
                for (final type in ExpenseBookType.values) ...[
                  Expanded(
                    child: _TypeButton(
                      type: type,
                      selected: type == _type,
                      onTap: () => _selectType(type),
                    ),
                  ),
                  if (type != ExpenseBookType.stock) const SizedBox(width: 6),
                ],
              ]),
              if (_type == ExpenseBookType.stock) ...[
                const SizedBox(height: 18),
                StockFundingForm(
                  initialDate: controller.entryDate,
                  amountFocusNode: _amountFocus,
                  onCancel: () => _selectType(ExpenseBookType.business),
                  onSaved: () => widget.onSaved?.call(),
                ),
              ] else ...[
                const SizedBox(height: 18),
                const _FieldTitle('Category *'),
                const SizedBox(height: 7),
                DropdownButtonFormField<ExpenseCategory>(
                  initialValue: controller.entryCategory,
                  key: ValueKey(
                      '${_type.name}-${controller.entryCategory.name}'),
                  isExpanded: true,
                  style: ExpenseDashboardTokens.body(14),
                  decoration: _inputDecoration(),
                  items: [
                    for (final category in _categories)
                      DropdownMenuItem(
                          value: category, child: Text(category.displayLabel)),
                  ],
                  onChanged: (category) {
                    if (category != null) {
                      setState(() => controller.setEntryCategory(category));
                    }
                  },
                ),
                if (controller.entryNeedsCustomLabel) ...[
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: controller.customLabelCtrl,
                    style: ExpenseDashboardTokens.body(14),
                    decoration: _inputDecoration(label: 'Specify category *'),
                    validator: (value) => value?.trim().isEmpty == true
                        ? 'Enter a category name'
                        : null,
                  ),
                ],
                const SizedBox(height: 16),
                const _FieldTitle('Amount (₹) *'),
                const SizedBox(height: 7),
                TextFormField(
                  controller: controller.amountCtrl,
                  focusNode: _amountFocus,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                        RegExp(r'^\d*\.?\d{0,2}')),
                  ],
                  textAlign: TextAlign.center,
                  style: ExpenseDashboardTokens.title(20),
                  decoration: _inputDecoration(hint: '0.00'),
                  validator: (value) {
                    final amount = double.tryParse(value?.trim() ?? '');
                    return amount == null || !amount.isFinite || amount <= 0
                        ? 'Enter an amount greater than zero'
                        : null;
                  },
                ),
                const SizedBox(height: 16),
                const _FieldTitle('Payment Mode *'),
                const SizedBox(height: 7),
                Wrap(spacing: 5, runSpacing: 5, children: [
                  for (final mode in PaymentMode.values)
                    ChoiceChip(
                      selected: controller.entryMode == mode,
                      label: Text(mode.displayLabel,
                          style: ExpenseDashboardTokens.body(12)),
                      onSelected: (_) => setState(() {
                        controller.setEntryMode(mode);
                      }),
                      selectedColor: ExpenseDashboardTokens.goldSoft,
                      side:
                          const BorderSide(color: ExpenseDashboardTokens.line),
                    ),
                ]),
                const SizedBox(height: 16),
                const _FieldTitle('Date *'),
                const SizedBox(height: 7),
                OutlinedButton.icon(
                  onPressed: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: controller.entryDate,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now(),
                    );
                    if (date != null) controller.setEntryDate(date);
                  },
                  icon: const Icon(Icons.calendar_today_outlined, size: 17),
                  label: Text(
                      DateFormat('d MMMM yyyy').format(controller.entryDate)),
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    foregroundColor: ExpenseDashboardTokens.ink,
                    side: const BorderSide(color: ExpenseDashboardTokens.line),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 13, vertical: 14),
                  ),
                ),
                const SizedBox(height: 16),
                const _FieldTitle('Vendor / Party Name'),
                const SizedBox(height: 7),
                TextFormField(
                  controller: controller.partyNameCtrl,
                  style: ExpenseDashboardTokens.body(14),
                  decoration: _inputDecoration(hint: 'e.g. Landlord, supplier'),
                ),
                const SizedBox(height: 16),
                const _FieldTitle('Description / Notes'),
                const SizedBox(height: 7),
                TextFormField(
                  controller: controller.descriptionCtrl,
                  style: ExpenseDashboardTokens.body(14),
                  maxLines: 3,
                  decoration: _inputDecoration(hint: 'Optional details'),
                ),
                const SizedBox(height: 18),
                Row(children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        controller.resetEntryForm();
                        setState(() => _type = ExpenseBookType.business);
                      },
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      onPressed: controller.isSaving ? null : _save,
                      style: FilledButton.styleFrom(
                        backgroundColor: ExpenseDashboardTokens.gold,
                        foregroundColor: Colors.white,
                      ),
                      child: Text(
                          controller.isSaving ? 'Saving...' : 'Save Expense'),
                    ),
                  ),
                ]),
              ],
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration({String? label, String? hint}) =>
      InputDecoration(
        labelText: label,
        hintText: hint,
        hintStyle: ExpenseDashboardTokens.body(14),
        labelStyle: ExpenseDashboardTokens.body(14),
        filled: true,
        fillColor: const Color(0xFFFCF8F2),
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(11)),
      );
}

class _FieldTitle extends StatelessWidget {
  const _FieldTitle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(
        label,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: ExpenseDashboardTokens.ink,
        ),
      );
}

class _TypeButton extends StatelessWidget {
  const _TypeButton({
    required this.type,
    required this.selected,
    required this.onTap,
  });

  final ExpenseBookType type;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          height: 76,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            color: selected
                ? ExpenseDashboardTokens.goldSoft
                : ExpenseDashboardTokens.surface,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? ExpenseDashboardTokens.gold
                  : ExpenseDashboardTokens.line,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                switch (type) {
                  ExpenseBookType.business => Icons.storefront_rounded,
                  ExpenseBookType.personal => Icons.person_outline_rounded,
                  ExpenseBookType.stock => Icons.inventory_2_outlined,
                },
                size: 23,
                color: selected
                    ? ExpenseDashboardTokens.gold
                    : ExpenseDashboardTokens.ink,
              ),
              const SizedBox(height: 4),
              Text(
                type.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: ExpenseDashboardTokens.ink),
              ),
            ],
          ),
        ),
      );
}
