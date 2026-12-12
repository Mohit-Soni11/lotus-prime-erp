import 'package:lotus_erp/core/feedback/app_notice.dart';
import 'package:flutter/material.dart';

import '../../../../features/finance/expense/reporting/expense_report_document.dart';
import '../../../../features/finance/expense/reporting/expense_report_export_service.dart';
import 'expense_dashboard_tokens.dart';

class ExpenseReportExportButton extends StatefulWidget {
  const ExpenseReportExportButton(
      {super.key, required this.buildReport, this.enabled = true});

  final ExpenseReportDocument Function() buildReport;
  final bool enabled;

  @override
  State<ExpenseReportExportButton> createState() =>
      _ExpenseReportExportButtonState();
}

class _ExpenseReportExportButtonState extends State<ExpenseReportExportButton> {
  bool _busy = false;

  Future<void> _export(ExpenseExportFormat format) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final path =
          await ExpenseReportExportService.save(widget.buildReport(), format);
      if (!mounted || path == null) return;
      AppNoticeMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Report saved: $path')),
      );
    } catch (error) {
      if (!mounted) return;
      AppNoticeMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save report: $error')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopupMenuButton<ExpenseExportFormat>(
        tooltip: 'Download report',
        enabled: !_busy && widget.enabled,
        onSelected: _export,
        itemBuilder: (_) => const [
          PopupMenuItem(
            value: ExpenseExportFormat.pdf,
            child: Text('Download PDF'),
          ),
          PopupMenuItem(
            value: ExpenseExportFormat.excel,
            child: Text('Download Excel (.xlsx)'),
          ),
        ],
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
          decoration: ExpenseDashboardTokens.card(),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(_busy ? Icons.hourglass_top_rounded : Icons.download_rounded,
                size: 18, color: ExpenseDashboardTokens.ink),
            const SizedBox(width: 7),
            Text(_busy ? 'Saving...' : 'Download',
                style: ExpenseDashboardTokens.body(13)),
            const SizedBox(width: 4),
            const Icon(Icons.arrow_drop_down_rounded, size: 18),
          ]),
        ),
      );
}
