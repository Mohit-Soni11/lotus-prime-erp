import 'package:lotus_erp/core/feedback/app_notice.dart';
import 'package:flutter/material.dart';

import '../../../constants/app_routes.dart';
import '../../../core/router/app_back_navigation.dart';
import '../../../logic/finance/cash_book/cash_book_dashboard_controller.dart';
import '../../../logic/finance/cash_book/cash_book_export_service.dart';
import '../../shared/lotus_module_app_bar.dart';
import 'cash_book_dashboard.dart';
import 'cash_book_design.dart';
import 'cash_book_ledger.dart';
import 'cash_book_reports.dart';

enum _CashBookPage { transactions, reports, summary }

class CashBookScreen extends StatefulWidget {
  const CashBookScreen({super.key, this.onBack, this.controller});
  final VoidCallback? onBack;
  final CashBookDashboardController? controller;

  @override
  State<CashBookScreen> createState() => _CashBookScreenState();
}

class _CashBookScreenState extends State<CashBookScreen> {
  late final CashBookDashboardController _controller;
  _CashBookPage _page = _CashBookPage.transactions;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? CashBookDashboardController();
  }

  @override
  void dispose() {
    if (widget.controller == null) _controller.dispose();
    super.dispose();
  }

  Future<void> _export(String format) async {
    if (_controller.loading || _controller.error != null) return;
    try {
      if (format == 'csv') {
        await CashBookExportService.exportCsv(_controller.exportData);
      } else {
        await CashBookExportService.printPdf(_controller.exportData);
      }
    } catch (error) {
      if (!mounted) return;
      AppNoticeMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Cash Book export failed: $error'),
      ));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: CashBookDesign.background,
        appBar: LotusModuleAppBar(
          onBack: widget.onBack ??
              () => AppBackNavigation.backOr(context, RoutePaths.dashboard),
          icon: Icons.savings_rounded,
          title: 'CASH BOOK',
        ),
        body: Theme(
          data: _bodyTheme(context),
          child: DefaultTextStyle.merge(
            style: const TextStyle(
                color: CashBookDesign.ink,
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
                                CashBookDashboard(controller: _controller),
                                const SizedBox(height: 18),
                                _workspace(),
                              ])
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                                SizedBox(
                                    width: 284,
                                    child: CashBookDashboard(
                                        controller: _controller)),
                                const SizedBox(width: 16),
                                Expanded(child: _workspace()),
                              ]),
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
          primary: CashBookDesign.gold,
          onPrimary: Colors.white,
          surface: Colors.white,
          onSurface: CashBookDesign.ink),
      textTheme: current.textTheme.apply(
          bodyColor: CashBookDesign.ink, displayColor: CashBookDesign.ink),
      iconTheme: const IconThemeData(color: CashBookDesign.ink),
      popupMenuTheme: const PopupMenuThemeData(
          color: Colors.white,
          surfaceTintColor: Colors.white,
          textStyle: TextStyle(
              color: CashBookDesign.ink, fontWeight: FontWeight.w700)),
      inputDecorationTheme: const InputDecorationTheme(
        hintStyle: TextStyle(color: CashBookDesign.ink),
        border: OutlineInputBorder(),
      ),
    );
  }

  Widget _workspace() => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(spacing: 9, runSpacing: 9, children: [
            _tab(_CashBookPage.transactions, 'Transactions',
                Icons.swap_horiz_rounded),
            _tab(_CashBookPage.reports, 'Reports', Icons.bar_chart_rounded),
            _tab(_CashBookPage.summary, 'Cash Summary', Icons.savings_rounded),
          ]),
          const SizedBox(height: 16),
          CashBookSurface(
              child: Padding(
            padding: const EdgeInsets.all(17),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.savings_rounded,
                      size: 30, color: CashBookDesign.gold),
                  SizedBox(width: 12),
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Cash Account',
                            style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w900,
                                color: CashBookDesign.ink)),
                        Text('Physical Cash / Shop Cash',
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: CashBookDesign.ink)),
                      ]),
                ]),
                Text(_controller.periodLabel,
                    style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: CashBookDesign.ink)),
              ],
            ),
          )),
          const SizedBox(height: 16),
          if (_controller.error case final message?)
            CashBookSurface(
                child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(children: [
                      Expanded(child: Text(message)),
                      TextButton(
                          onPressed: _controller.retry,
                          child: const Text('Retry')),
                    ])))
          else ...[
            _periodMetrics(),
            const SizedBox(height: 16),
            CashBookSurface(
                child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Text(
                  switch (_page) {
                    _CashBookPage.transactions => 'Cash Transactions',
                    _CashBookPage.reports => 'Cash Reports',
                    _CashBookPage.summary => 'Cash Summary',
                  },
                  style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: CashBookDesign.ink)),
            )),
            const SizedBox(height: 10),
            switch (_page) {
              _CashBookPage.transactions =>
                CashBookLedger(controller: _controller, onExport: _export),
              _CashBookPage.reports =>
                CashBookReports(controller: _controller, onExport: _export),
              _CashBookPage.summary =>
                CashBookSummaryView(controller: _controller),
            },
          ],
        ],
      );

  Widget _periodMetrics() => LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth >= 780
              ? (constraints.maxWidth - 30) / 4
              : constraints.maxWidth >= 460
                  ? (constraints.maxWidth - 10) / 2
                  : constraints.maxWidth;
          final summary = _controller.summary;
          return Wrap(spacing: 10, runSpacing: 10, children: [
            SizedBox(
                width: width,
                child: CashBookMetric(
                    label: 'Total Available Balance',
                    value: _controller.totalAvailableBalance,
                    icon: Icons.account_balance_wallet_rounded,
                    accent: CashBookDesign.gold,
                    highlighted: true)),
            SizedBox(
                width: width,
                child: CashBookMetric(
                    label: 'Cash In',
                    value: _controller.loading ? null : summary.totalIncome,
                    icon: Icons.south_rounded,
                    accent: CashBookDesign.green)),
            SizedBox(
                width: width,
                child: CashBookMetric(
                    label: 'Cash Out',
                    value: _controller.loading ? null : summary.totalExpense,
                    icon: Icons.north_rounded,
                    accent: CashBookDesign.red)),
            SizedBox(
                width: width,
                child: CashBookMetric(
                    label: 'Closing Cash',
                    value: _controller.loading ? null : summary.closingBalance,
                    icon: Icons.savings_rounded,
                    accent: CashBookDesign.gold,
                    highlighted: true)),
          ]);
        },
      );

  Widget _tab(_CashBookPage page, String label, IconData icon) {
    final active = _page == page;
    return Material(
      color: active ? CashBookDesign.gold : Colors.white,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: () => setState(() => _page = page),
        borderRadius: BorderRadius.circular(11),
        child: Container(
          width: 172,
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
              border: Border.all(
                  color: active ? CashBookDesign.gold : CashBookDesign.border),
              borderRadius: BorderRadius.circular(11)),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon,
                size: 18, color: active ? Colors.white : CashBookDesign.ink),
            const SizedBox(width: 7),
            Flexible(
                child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                            color: active ? Colors.white : CashBookDesign.ink,
                            fontWeight: FontWeight.w800)))),
          ]),
        ),
      ),
    );
  }
}
