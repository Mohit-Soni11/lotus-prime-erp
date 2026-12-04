import 'package:flutter/material.dart';

import '../../../constants/app_routes.dart';
import '../../../core/router/app_back_navigation.dart';
import '../../../logic/finance/bank_book/bank_book_controller.dart';
import '../../../logic/finance/bank_book/bank_book_export_service.dart';
import '../../../theme/finance/bank_book/bank_book_theme.dart';
import '../../shared/lotus_module_app_bar.dart';
import 'bank_book_dashboard.dart';
import 'bank_book_account_cards.dart';
import 'bank_book_insights.dart';
import 'bank_book_ledger.dart';
import 'bank_book_unassigned_movements.dart';

enum _BankBookPage { transactions, reconciliation, reports, summary }

class BankBookScreen extends StatefulWidget {
  const BankBookScreen({super.key, this.onBack, this.title});

  final VoidCallback? onBack;
  final String? title;

  @override
  State<BankBookScreen> createState() => _BankBookScreenState();
}

class _BankBookScreenState extends State<BankBookScreen> {
  late final BankBookController _controller;
  _BankBookPage _page = _BankBookPage.transactions;

  @override
  void initState() {
    super.initState();
    _controller = BankBookController();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _export(String format) async {
    final data = _controller.exportData;
    if (data == null) return;
    try {
      if (format == 'csv') {
        await BankBookExportService.exportCsv(data);
      } else {
        await BankBookExportService.printPdf(data);
      }
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Bank ledger export failed: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: BankBookColors.bodyBg,
        appBar: LotusModuleAppBar(
          onBack: widget.onBack ??
              () => AppBackNavigation.backOr(context, RoutePaths.dashboard),
          icon: Icons.account_balance_rounded,
          title: (widget.title ?? 'Bank Book').toUpperCase(),
        ),
        body: Theme(
          data: _bodyTheme(context),
          child: DefaultTextStyle.merge(
            style: const TextStyle(color: BankBookColors.textPrimary),
            child: ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: constraints.maxWidth < 1060
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              BankBookDashboard(controller: _controller),
                              const SizedBox(height: 18),
                              _workspace(),
                            ],
                          )
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(
                                width: 284,
                                child:
                                    BankBookDashboard(controller: _controller),
                              ),
                              const SizedBox(width: 16),
                              Expanded(child: _workspace()),
                            ],
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

  ThemeData _bodyTheme(BuildContext context) {
    final current = Theme.of(context);
    return current.copyWith(
      colorScheme: const ColorScheme.light(
        primary: Color(0xFFB98600),
        onPrimary: Colors.white,
        surface: Colors.white,
        onSurface: BankBookColors.textPrimary,
      ),
      textTheme: current.textTheme.apply(
        bodyColor: BankBookColors.textPrimary,
        displayColor: BankBookColors.textPrimary,
      ),
      iconTheme: const IconThemeData(color: BankBookColors.textPrimary),
      inputDecorationTheme: const InputDecorationTheme(
        labelStyle: TextStyle(color: BankBookColors.textPrimary),
        hintStyle: TextStyle(color: Color(0xFF64748B)),
        prefixIconColor: BankBookColors.textPrimary,
        border: OutlineInputBorder(),
      ),
    );
  }

  Widget _workspace() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _tabs(),
          const SizedBox(height: 16),
          Row(children: [
            ChoiceChip(
              label: Text('All Accounts · ${_controller.accounts.length}'),
              selected: _controller.selectedAccount == null,
              selectedColor: const Color(0xFFB98600),
              labelStyle: TextStyle(
                color: _controller.selectedAccount == null
                    ? Colors.white
                    : BankBookColors.textPrimary,
                fontWeight: FontWeight.w800,
              ),
              onSelected: (_) => _controller.showAllAccounts(),
            ),
          ]),
          const SizedBox(height: 10),
          BankBookAccountCards(controller: _controller),
          const SizedBox(height: 16),
          _workspaceHeader(),
          const SizedBox(height: 10),
          if (_controller.errorMessage case final message?)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1F1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(message,
                  style: const TextStyle(color: BankBookColors.danger)),
            )
          else if (_page == _BankBookPage.transactions ||
              _page == _BankBookPage.reconciliation) ...[
            if (_page == _BankBookPage.reconciliation) ...[
              BankBookUnassignedMovements(controller: _controller),
              if (_controller.unassignedMovements.isNotEmpty)
                const SizedBox(height: 12),
            ],
            BankBookLedger(
              controller: _controller,
              reconciliationOnly: _page == _BankBookPage.reconciliation,
              onExport: _export,
            ),
          ] else
            BankBookInsights(
              controller: _controller,
              isReport: _page == _BankBookPage.reports,
              onExport: _export,
            ),
        ],
      );

  Widget _workspaceHeader() => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: BankBookColors.bodyBorder),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 14,
          runSpacing: 10,
          children: [
            Text(
              switch (_page) {
                _BankBookPage.transactions =>
                  '${_controller.selectedAccount?.bankName ?? 'All Banks'} · Transactions',
                _BankBookPage.reconciliation => 'Bank Reconciliation',
                _BankBookPage.reports => 'Bank Reports',
                _BankBookPage.summary => 'Bank Summary',
              },
              style: const TextStyle(
                color: BankBookColors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );

  Widget _tabs() {
    const labels = {
      _BankBookPage.transactions: ('Transactions', Icons.swap_horiz_rounded),
      _BankBookPage.reconciliation: ('Reconciliation', Icons.task_alt_rounded),
      _BankBookPage.reports: ('Reports', Icons.bar_chart_rounded),
      _BankBookPage.summary: ('Bank Summary', Icons.account_balance_rounded),
    };
    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: [
        for (final page in _BankBookPage.values)
          Material(
            color: _page == page ? const Color(0xFFB98600) : Colors.white,
            borderRadius: BorderRadius.circular(11),
            child: InkWell(
              borderRadius: BorderRadius.circular(11),
              onTap: () => setState(() => _page = page),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 17, vertical: 13),
                decoration: BoxDecoration(
                  border: Border.all(
                      color: _page == page
                          ? const Color(0xFFB98600)
                          : BankBookColors.bodyBorder),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(labels[page]!.$2,
                        size: 18,
                        color: _page == page
                            ? Colors.white
                            : BankBookColors.textPrimary),
                    const SizedBox(width: 8),
                    Text(labels[page]!.$1,
                        style: TextStyle(
                            color: _page == page
                                ? Colors.white
                                : BankBookColors.textPrimary,
                            fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}
