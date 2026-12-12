import 'package:lotus_erp/core/feedback/app_notice.dart';
import 'package:flutter/material.dart';

import '../../../constants/app_routes.dart';
import '../../../core/router/app_back_navigation.dart';
import '../../../logic/finance/bank_book/bank_book_controller.dart';
import '../../../logic/finance/bank_book/bank_book_export_service.dart';
import '../../../theme/finance/bank_book/bank_book_theme.dart';
import '../../shared/lotus_module_app_bar.dart';
import 'bank_book_dashboard.dart';
import 'bank_book_account_cards.dart';
import 'bank_book_report.dart';
import 'bank_book_summary.dart';
import 'bank_book_ledger.dart';

enum _BankBookPage { transactions, reports, summary }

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
      AppNoticeMessenger.of(context).showSnackBar(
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
            style: const TextStyle(
                color: BankBookColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700),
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
      brightness: Brightness.light,
      canvasColor: Colors.white,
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
      popupMenuTheme: const PopupMenuThemeData(
        color: Colors.white,
        surfaceTintColor: Colors.white,
        textStyle: TextStyle(
            color: BankBookColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        titleTextStyle: TextStyle(
            color: BankBookColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w800),
        contentTextStyle: TextStyle(
            color: BankBookColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700),
      ),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
        foregroundColor: BankBookColors.textPrimary,
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
      )),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
        backgroundColor: const Color(0xFFB98600),
        foregroundColor: Colors.white,
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
      )),
      dataTableTheme: const DataTableThemeData(
        dataTextStyle: TextStyle(
            color: BankBookColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        labelStyle: TextStyle(
            color: BankBookColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w700),
        hintStyle: TextStyle(
            color: BankBookColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w600),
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
          else if (_page == _BankBookPage.transactions) ...[
            BankBookLedger(
              controller: _controller,
              onExport: _export,
            ),
          ] else if (_page == _BankBookPage.reports)
            BankBookReport(controller: _controller, onExport: _export)
          else
            BankBookSummaryView(controller: _controller),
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
      _BankBookPage.reports: ('Reports', Icons.bar_chart_rounded),
      _BankBookPage.summary: ('Bank Summary', Icons.account_balance_rounded),
    };
    return Wrap(
      spacing: 9,
      runSpacing: 9,
      children: [
        for (final page in _BankBookPage.values)
          _tabCard(
            label: labels[page]!.$1,
            icon: labels[page]!.$2,
            active: _page == page,
            onTap: () => setState(() => _page = page),
          ),
        _tabCard(
          label: 'All Accounts · ${_controller.accounts.length}',
          icon: Icons.account_balance_rounded,
          active: _controller.selectedAccount == null,
          subtleActive: true,
          onTap: () {
            _controller.showAllAccounts();
            setState(() => _page = _BankBookPage.transactions);
          },
        ),
      ],
    );
  }

  Widget _tabCard({
    required String label,
    required IconData icon,
    required bool active,
    required VoidCallback onTap,
    bool subtleActive = false,
  }) {
    final filled = active && !subtleActive;
    return Semantics(
      button: true,
      selected: active,
      child: Material(
        color: filled
            ? const Color(0xFFB98600)
            : active
                ? const Color(0xFFFFF4D7)
                : Colors.white,
        borderRadius: BorderRadius.circular(11),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(11),
          child: Container(
            width: 172,
            height: 50,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              border: Border.all(
                color: active
                    ? const Color(0xFFB98600)
                    : BankBookColors.bodyBorder,
              ),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon,
                    size: 18,
                    color: filled ? Colors.white : BankBookColors.textPrimary),
                const SizedBox(width: 8),
                Flexible(
                    child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: filled ? Colors.white : BankBookColors.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                )),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
