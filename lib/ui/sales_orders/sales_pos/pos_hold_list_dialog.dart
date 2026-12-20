// ==========================================
// FILE: pos_hold_list_dialog.dart
// TYPE: UI Component
// DESCRIPTION: Displays held POS bills and supports restore or delete actions.
// ==========================================

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../theme/sales/sales_pos_theme/sales_pos_theme.dart';
import '../../../logic/sales_orders/sales_pos/pos_billing_controller.dart';
import '../../../models/sales_orders/sales_pos_models/pos_hold_bill_model.dart';
part 'pos_hold_list_dialog_hold_card.dart';

class PosHoldListDialog extends StatefulWidget {
  final PosBillingController ctrl;
  const PosHoldListDialog({super.key, required this.ctrl});

  @override
  State<PosHoldListDialog> createState() => _PosHoldListDialogState();
}

class _PosHoldListDialogState extends State<PosHoldListDialog>
    with TickerProviderStateMixin {
  late AnimationController _headerAnimCtrl;
  late Animation<double> _headerFade;
  late Animation<Offset> _headerSlide;

  String? _deletingId;

  @override
  void initState() {
    super.initState();
    _headerAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _headerFade =
        CurvedAnimation(parent: _headerAnimCtrl, curve: Curves.easeOut);
    _headerSlide =
        Tween<Offset>(begin: const Offset(0, -0.15), end: Offset.zero).animate(
            CurvedAnimation(parent: _headerAnimCtrl, curve: Curves.easeOut));
    _headerAnimCtrl.forward();
  }

  @override
  void dispose() {
    _headerAnimCtrl.dispose();
    super.dispose();
  }

  Future<void> _confirmAndDelete(
      BuildContext context, PosHoldBillModel hold) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SalesPosColors.shellBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: const Text("Discard Invoice?",
            style: TextStyle(
                color: SalesPosColors.shellTextTitle,
                fontSize: SalesPosStyles.fontTitle,
                fontWeight: FontWeight.w900)),
        content: Text(
          "This will permanently discard the parked invoice for "
          "${hold.customerName.isEmpty ? 'Walk-in Customer' : hold.customerName}.",
          style: const TextStyle(
              color: SalesPosColors.shellTextTitle,
              fontSize: SalesPosStyles.fontInput,
              fontWeight: FontWeight.w600,
              height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel",
                style: TextStyle(
                    color: SalesPosColors.shellTextMuted,
                    fontWeight: FontWeight.w700,
                    fontSize: SalesPosStyles.fontBody)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: SalesPosColors.danger,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Discard",
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: SalesPosStyles.fontBody)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() => _deletingId = hold.holdId);
      await Future.delayed(const Duration(milliseconds: 300));

      widget.ctrl.deleteHeldBill(hold.holdId);

      if (mounted) setState(() => _deletingId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: _buildDialogBody(context),
    );
  }

  Widget _buildDialogBody(BuildContext context) {
    return Container(
      width: 540,
      constraints: const BoxConstraints(maxHeight: 680),
      decoration: BoxDecoration(
        color: SalesPosColors.shellBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: SalesPosColors.brandGold.withValues(alpha: 0.25),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.50),
            blurRadius: 48,
            offset: const Offset(0, 16),
          ),
          BoxShadow(
            color: SalesPosColors.brandGold.withValues(alpha: 0.06),
            blurRadius: 80,
            spreadRadius: 4,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildHeader(),
            const _GoldDivider(),
            Flexible(
              child: ListenableBuilder(
                listenable: widget.ctrl,
                builder: (context, _) => _buildBody(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return FadeTransition(
      opacity: _headerFade,
      child: SlideTransition(
        position: _headerSlide,
        child: Container(
          padding: const EdgeInsets.fromLTRB(22, 20, 14, 20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                SalesPosColors.brandGold.withValues(alpha: 0.08),
                Colors.transparent,
              ],
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: SalesPosColors.brandGold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: SalesPosColors.brandGold.withValues(alpha: 0.30)),
                ),
                child: const Icon(Icons.pause_circle_outline_rounded,
                    color: SalesPosColors.brandGold, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "PARKED INVOICES",
                      style: TextStyle(
                        color: SalesPosColors.shellTextTitle,
                        fontSize: SalesPosStyles.fontValue,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      "${widget.ctrl.heldBills.length} bill${widget.ctrl.heldBills.length == 1 ? '' : 's'} on hold",
                      style: const TextStyle(
                          color: SalesPosColors.shellTextMuted,
                          fontSize: SalesPosStyles.fontLabel,
                          fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              if (widget.ctrl.heldBills.isNotEmpty)
                // PERFECTLY CENTERED BADGE
                Container(
                  margin: const EdgeInsets.only(right: 8),
                  constraints:
                      const BoxConstraints(minWidth: 32, minHeight: 32),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: SalesPosColors.brandGold,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    widget.ctrl.heldBills.length.toString(),
                    style: const TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w900,
                        fontSize: SalesPosStyles.fontInput,
                        height: 1.0), // height 1.0 ensures vertical centering
                  ),
                ),
              IconButton(
                icon: const Icon(Icons.close_rounded,
                    color: SalesPosColors.shellTextMuted, size: 24),
                onPressed: () => Navigator.pop(context),
                style: IconButton.styleFrom(
                  backgroundColor:
                      SalesPosColors.bodyBorder.withValues(alpha: 0.3),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (widget.ctrl.heldBills.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      shrinkWrap: true,
      itemCount: widget.ctrl.heldBills.length,
      itemBuilder: (context, index) {
        final hold = widget.ctrl.heldBills[index];
        return _AnimatedHoldCard(
          key: ValueKey(hold.holdId),
          hold: hold,
          index: index,
          isDeleting: _deletingId == hold.holdId,
          onResume: () {
            widget.ctrl.resumeBill(hold.holdId);
            Navigator.pop(context);
          },
          onDelete: () => _confirmAndDelete(context, hold),
        );
      },
    );
  }

  Widget _buildEmptyState() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 52, horizontal: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              color: SalesPosColors.brandGold.withValues(alpha: 0.08),
              shape: BoxShape.circle,
              border: Border.all(
                  color: SalesPosColors.brandGold.withValues(alpha: 0.20),
                  width: 1.5),
            ),
            child: const Icon(Icons.inbox_outlined,
                color: SalesPosColors.brandGold, size: 36),
          ),
          const SizedBox(height: 18),
          const Text(
            "No Parked Invoices",
            style: TextStyle(
                color: SalesPosColors.shellTextTitle,
                fontSize: SalesPosStyles.fontTitle,
                fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          const Text(
            "Bills you put on hold will appear here.\nUse HOLD button to park an active invoice.",
            textAlign: TextAlign.center,
            style: TextStyle(
                color: SalesPosColors.shellTextMuted,
                fontSize: SalesPosStyles.fontBody,
                fontWeight: FontWeight.w600,
                height: 1.6),
          ),
          const SizedBox(height: 28),
          OutlinedButton(
            onPressed: () => Navigator.pop(context),
            style: OutlinedButton.styleFrom(
              foregroundColor: SalesPosColors.brandGold,
              side:
                  const BorderSide(color: SalesPosColors.brandGold, width: 2.0),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10)),
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            ),
            child: const Text("Back to Billing",
                style: TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: SalesPosStyles.fontBody)),
          ),
        ],
      ),
    );
  }
}
