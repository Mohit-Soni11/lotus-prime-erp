import 'package:flutter/material.dart';

import '../../../logic/finance/expense/expense_controller.dart';
import '../../../models/finance/expense/expense_draft.dart';
import '../../../theme/finance/expense/expense_theme.dart';
import 'dashboard/expense_dashboard_body.dart';
import 'expense_app_bar.dart';
import 'expense_entry_dialog.dart';

class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({
    super.key,
    this.onBack,
    this.initialDate,
    this.initialReference,
    this.initialDraftAmount,
    this.initialDraft,
  });

  final VoidCallback? onBack;
  final DateTime? initialDate;
  final String? initialReference;
  final double? initialDraftAmount;
  final ExpenseDraft? initialDraft;

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  late final ExpenseController _controller;
  final _dashboardKey = GlobalKey<ExpenseDashboardBodyState>();

  @override
  void initState() {
    super.initState();
    _controller = ExpenseController(
      initialDate: widget.initialDraft?.date ?? widget.initialDate,
      initialReference: widget.initialReference,
    );
    final amount = widget.initialDraft?.amount ?? widget.initialDraftAmount;
    if (amount != null && amount.isFinite && amount > 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _showAddExpenseDialog(
          initialAmount: amount,
          initialDraft: widget.initialDraft,
        );
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _showAddExpenseDialog({
    double? initialAmount,
    ExpenseDraft? initialDraft,
  }) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (context) => ExpenseEntryDialog(
        ctrl: _controller,
        initialAmount: initialAmount,
        initialDraft: initialDraft,
      ),
    ).then((_) {
      if (mounted) _controller.resetEntryForm();
    });
  }

  void _openEntry() {
    _dashboardKey.currentState?.focusEntry();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: ExpenseColors.bodyBg,
        appBar: ExpenseAppBar(
          onBack: widget.onBack ?? () => Navigator.pop(context),
          ctrl: _controller,
          onAddExpense: _openEntry,
        ),
        body: SafeArea(
          child: ExpenseDashboardBody(
            key: _dashboardKey,
            controller: _controller,
            openCompactEntry: _showAddExpenseDialog,
          ),
        ),
      );
}
