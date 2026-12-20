// ==========================================
// FILE: pos_master_sale_screen.dart
// TYPE: Main Screen Assembly (Motherboard)
// AUTHOR: Senior System Architect
// DESCRIPTION: Main shell connecting the POS workspace components.
//               Parent NEVER rebuilds (True Zero-Lag).
//               Global tap-to-unfocus added for premium UX.
// Removed deprecated login badge parameters.
// ==========================================

import 'package:flutter/material.dart';

import '../../../logic/sales_orders/sales_pos/pos_billing_controller.dart';
import '../../../theme/sales/sales_pos_theme/sales_pos_theme.dart';

import 'pos_app_bar.dart';
import 'pos_top_control_bar.dart';
import 'pos_invoice_status_bar.dart';
import 'pos_customer_details_panel.dart';
import 'pos_sale_items_table.dart';
import 'pos_trade_in_table.dart';
import 'pos_right_billing_panel.dart';

class PosMasterSaleScreen extends StatefulWidget {
  const PosMasterSaleScreen({
    super.key,
    this.editBillId,
    this.convertAdvanceId,
    this.initialCustomerId,
    this.onBack,
  });

  final int? editBillId;
  final int? convertAdvanceId;
  final int? initialCustomerId;
  final VoidCallback? onBack;

  @override
  State<PosMasterSaleScreen> createState() => _PosMasterSaleScreenState();
}

class _PosMasterSaleScreenState extends State<PosMasterSaleScreen> {
  //  The master controller driving the entire screen
  late final PosBillingController _ctrl;
  bool _isLoadingEditBill = false;
  String? _editLoadError;
  bool _isLoadingAdvanceConversion = false;
  String? _advanceConversionError;

  @override
  void initState() {
    super.initState();
    _ctrl = PosBillingController();
    final editBillId = widget.editBillId;
    if (editBillId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _loadEditBill(editBillId);
      });
    } else {
      final convertAdvanceId = widget.convertAdvanceId;
      if (convertAdvanceId != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _loadAdvanceConversion(convertAdvanceId);
        });
      } else if (widget.initialCustomerId != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _ctrl.selectCustomerById(widget.initialCustomerId!);
        });
      }
    }
  }

  Future<void> _loadEditBill(int billId) async {
    if (!mounted) return;
    setState(() {
      _isLoadingEditBill = true;
      _editLoadError = null;
    });

    final loaded = await _ctrl.initializeForEdit(billId);
    if (!mounted) return;

    setState(() {
      _isLoadingEditBill = false;
      _editLoadError = loaded
          ? null
          : _ctrl.editLoadError ?? 'Bill could not be loaded for editing.';
    });
  }

  Future<void> _loadAdvanceConversion(int orderId) async {
    if (!mounted) return;
    setState(() {
      _isLoadingAdvanceConversion = true;
      _advanceConversionError = null;
    });

    final loaded = await _ctrl.initializeFromAdvanceOrder(orderId);
    if (!mounted) return;

    setState(() {
      _isLoadingAdvanceConversion = false;
      _advanceConversionError = loaded
          ? null
          : _ctrl.advanceConversionError ??
              'Advance order could not be loaded for conversion.';
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    //  Global Unfocus: Tapping anywhere outside a text field hides the keyboard
    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        backgroundColor: SalesPosColors.bodyBg,

        //  Top app bar
        appBar: PosAppBar(
          title: widget.editBillId != null
              ? 'Edit Sales Invoice'
              : widget.convertAdvanceId != null
                  ? 'Convert Advance to Sale'
                  : 'New Sales',
          onBack: widget.onBack ?? () => Navigator.maybePop(context),
        ),

        body: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoadingEditBill || _isLoadingAdvanceConversion) {
      return const Center(
        child: CircularProgressIndicator(color: SalesPosColors.brandGold),
      );
    }

    final loadError = _editLoadError ?? _advanceConversionError;
    if (loadError != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.receipt_long_rounded,
              color: SalesPosColors.bodyTextMuted,
              size: 44,
            ),
            const SizedBox(height: 12),
            Text(
              loadError,
              style: const TextStyle(
                color: SalesPosColors.textDark,
                fontSize: SalesPosStyles.fontValue,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: widget.onBack ?? () => Navigator.maybePop(context),
              child: const Text('Back'),
            ),
          ],
        ),
      );
    }

    return PosWorkspace(ctrl: _ctrl);
  }
}

class PosWorkspace extends StatelessWidget {
  const PosWorkspace({super.key, required this.ctrl});
  final PosBillingController ctrl;
  @override
  Widget build(BuildContext context) {
    return SafeArea(
        child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: LayoutBuilder(builder: (context, box) {
              final scale = (MediaQuery.textScalerOf(context).scale(14) / 14)
                  .clamp(1.0, 1.5);
              final entry = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    IntrinsicHeight(
                        child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                          Expanded(
                              flex: 55, child: PosTopControlBar(ctrl: ctrl)),
                          const SizedBox(width: 16),
                          Expanded(
                              flex: 45, child: PosInvoiceStatusBar(ctrl: ctrl)),
                        ])),
                    const SizedBox(height: 16),
                    PosCustomerDetailsPanel(ctrl: ctrl),
                    const SizedBox(height: 16),
                    PosSaleItemsTable(ctrl: ctrl),
                    const SizedBox(height: 16),
                    PosTradeInTable(ctrl: ctrl),
                    const SizedBox(height: 18),
                  ]);
              final billing = PosRightBillingPanel(ctrl: ctrl);
              // Put settlement below the invoice if the two panels no longer fit.
              if (box.maxWidth < 1210 * scale) {
                final minEntry = 828 * scale;
                return SingleChildScrollView(
                    controller: ctrl.tableScrollCtrl,
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (box.maxWidth >= minEntry)
                            entry
                          else
                            SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: SizedBox(width: minEntry, child: entry)),
                          SizedBox(
                              height: box.maxHeight.clamp(690.0, 1060.0),
                              child: billing),
                        ]));
              }
              return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                        child: SingleChildScrollView(
                            controller: ctrl.tableScrollCtrl, child: entry)),
                    const SizedBox(width: 16),
                    SizedBox(
                        width: (box.maxWidth * .30)
                            .clamp(366 * scale, 560 * scale),
                        child: billing),
                  ]);
            })));
  }
}
