import 'package:lotus_erp/core/pdf/lotus_pdf_field.dart';
import 'package:lotus_erp/core/pdf/lotus_pdf_theme.dart';
import 'package:lotus_erp/core/printing/print_document_action.dart';
import 'dart:async';

import 'package:lotus_erp/core/domain/rupee_precision.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../due_receipt_history/due_receipt_history_screen.dart';
import '../../../logic/finance/due_collection_entry/due_collection_entry_controller.dart';
import '../../../models/finance/due_collection_entry/due_collection_entry_model.dart';
import '../../../theme/finance/due_collection_entry/due_collection_entry_theme.dart';
import '../../shared/system_status_badge.dart';
import '../../shared/bank_account_selection_field.dart';
import 'due_collection_app_bar.dart';
import 'due_collection_empty_state.dart';
import 'due_collection_summary.dart';

part 'due_collection_notice.dart';
part 'due_collection_customer_list.dart';
part 'due_collection_customer_detail.dart';
part 'due_collection_form.dart';
part 'due_collection_receipt_widgets.dart';
part 'due_collection_payment_fields.dart';
part 'due_collection_payment_setup.dart';
part 'due_collection_save_actions.dart';
part 'due_collection_entry_receipt.dart';
part 'due_collection_receipt_history.dart';

enum _PremiumNoticeType { success, warning, error }

class DueCollectionEntryScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final int? initialCustomerId;
  final String? initialCustomerName;
  final String? initialMobile;
  final String? initialBillNo;
  final DueCollectionEntryController? controller;

  const DueCollectionEntryScreen({
    super.key,
    this.onBack,
    this.initialCustomerId,
    this.initialCustomerName,
    this.initialMobile,
    this.initialBillNo,
    this.controller,
  });

  @override
  State<DueCollectionEntryScreen> createState() =>
      _DueCollectionEntryScreenState();
}

class _DueCollectionEntryScreenState extends State<DueCollectionEntryScreen> {
  late final DueCollectionEntryController _ctrl;
  OverlayEntry? _noticeEntry;
  Timer? _noticeTimer;

  @override
  void initState() {
    super.initState();
    _ctrl = widget.controller ?? DueCollectionEntryController();
    _ctrl.openDueProfile(
      customerId: widget.initialCustomerId,
      customerName: widget.initialCustomerName,
      mobile: widget.initialMobile,
      billNo: widget.initialBillNo,
    );
  }

  @override
  void dispose() {
    _noticeTimer?.cancel();
    _noticeEntry?.remove();
    if (widget.controller == null) _ctrl.dispose();
    super.dispose();
  }

  void _handleBack() {
    if (!mounted) return;
    if (widget.onBack != null) {
      widget.onBack!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  Future<void> _handleSave({bool printReceipt = false}) async {
    final receiptBill = _ctrl.selectedBill;
    final result = await _ctrl.saveCollection();
    if (!mounted) return;
    _showPremiumNotice(
      result.message,
      type: result.success
          ? _PremiumNoticeType.success
          : _PremiumNoticeType.error,
    );

    if (result.success && printReceipt && receiptBill != null) {
      await _printDueReceipt(receiptBill);
    }
  }

  void _showPremiumNotice(String message, {required _PremiumNoticeType type}) {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    _dismissPremiumNotice();
    final entry = OverlayEntry(
      builder: (_) => _PremiumNoticeToast(
        message: message,
        type: type,
        onClose: _dismissPremiumNotice,
      ),
    );
    _noticeEntry = entry;
    overlay.insert(entry);
    _noticeTimer = Timer(
      const Duration(milliseconds: 3400),
      _dismissPremiumNotice,
    );
  }

  void _dismissPremiumNotice() {
    _noticeTimer?.cancel();
    _noticeTimer = null;
    _noticeEntry?.remove();
    _noticeEntry = null;
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: ListenableBuilder(
        listenable: _ctrl,
        builder: (context, _) {
          return Scaffold(
            backgroundColor: DueCollectionEntryColors.bodyBg,
            appBar: DueCollectionAppBar(
              onBack: _handleBack,
              status: _ctrl.isLoading
                  ? SystemStatus.loading
                  : _ctrl.isDataUnavailable
                      ? SystemStatus.unavailable
                      : SystemStatus.online,
              onReset: _ctrl.selectedCustomer != null || _ctrl.hasSearchQuery
                  ? _ctrl.resetEntry
                  : null,
            ),
            body: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 980 &&
                      constraints.maxHeight >= 650;
                  final empty = !_ctrl.isLoading &&
                      (_ctrl.isDataUnavailable || _ctrl.allBillCount == 0);
                  final summary = DueCollectionSummary(
                    stats: _ctrl.stats,
                    isLoading: _ctrl.isLoading,
                  );
                  final messages = <Widget>[
                    if (_ctrl.errorMessage != null && !_ctrl.isDataUnavailable)
                      _MessageBox(message: _ctrl.errorMessage!, isError: true),
                    if (_ctrl.successMessage != null)
                      _MessageBox(
                          message: _ctrl.successMessage!, isError: false),
                  ];
                  if (wide) {
                    return Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          summary,
                          for (final message in messages) ...[
                            const SizedBox(height: 12),
                            message,
                          ],
                          const SizedBox(height: 16),
                          if (empty || _ctrl.isLoading)
                            DueCollectionEmptyState(
                              isLoading: _ctrl.isLoading,
                              errorMessage: _ctrl.isDataUnavailable
                                  ? _ctrl.errorMessage
                                  : null,
                            )
                          else
                            Expanded(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                      flex: 7,
                                      child:
                                          _BillList(ctrl: _ctrl, inset: false)),
                                  const SizedBox(width: 16),
                                  Expanded(
                                    flex: 4,
                                    child: _CollectionPanel(
                                      ctrl: _ctrl,
                                      inset: false,
                                      onSave: () => _handleSave(),
                                      onSaveAndPrint: () =>
                                          _handleSave(printReceipt: true),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    );
                  }
                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        summary,
                        for (final message in messages) ...[
                          const SizedBox(height: 12),
                          message,
                        ],
                        const SizedBox(height: 14),
                        if (empty || _ctrl.isLoading)
                          DueCollectionEmptyState(
                            isLoading: _ctrl.isLoading,
                            errorMessage: _ctrl.isDataUnavailable
                                ? _ctrl.errorMessage
                                : null,
                          )
                        else ...[
                          SizedBox(
                              height: 520,
                              child: _BillList(ctrl: _ctrl, inset: false)),
                          const SizedBox(height: 14),
                          _CollectionPanel(
                            ctrl: _ctrl,
                            inset: false,
                            embedded: true,
                            onSave: () => _handleSave(),
                            onSaveAndPrint: () =>
                                _handleSave(printReceipt: true),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}
