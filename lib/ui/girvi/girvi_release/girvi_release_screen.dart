// =============================================================================
// FILE        : girvi_release_screen.dart
// MODULE      : Girvi / Pawn
// LAYER       : UI / Screen
// DESCRIPTION : Girvi Release (Redemption) screen.
//               Shows loan summary, auto-computed principal + interest +
//               penalty breakdown, editable penalty, payment mode selector,
//               and confirmation dialog before final release.
//               - App Bar extracted to girvi_release_app_bar.dart
// =============================================================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lotus_erp/features/authentication/application/auth_service.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import 'package:lotus_erp/database/db/app_database.dart';
import '../../../logic/girvi/girvi_controllers.dart';
import '../../../models/girvi/girvi_enums.dart';
import '../../../models/girvi/girvi_loan_model.dart';
import '../../../theme/girvi/girvi_theme.dart';
import 'girvi_release_app_bar.dart'; // NAYA IMPORT
import '../shared/girvi_shared_widgets.dart';
import 'package:lotus_erp/core/feedback/app_feedback.dart';
part 'girvi_release_settlement.dart';
part 'girvi_release_actions.dart';

class GirviReleaseScreen extends StatefulWidget {
  final GirviLoanModel loan;
  final String customerName;
  final AppDatabase db;
  final VoidCallback? onReleased;

  const GirviReleaseScreen({
    super.key,
    required this.loan,
    required this.customerName,
    required this.db,
    this.onReleased,
  });

  @override
  State<GirviReleaseScreen> createState() => _GirviReleaseScreenState();
}

class _GirviReleaseScreenState extends State<GirviReleaseScreen>
    with TickerProviderStateMixin {
  late final GirviReleaseController _ctrl;
  final _penaltyCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  final _fmt = NumberFormat('#,##,##0.00', 'en_IN');
  final _dateFmt = DateFormat('dd MMM yyyy');

  static const int _sectionCount = 3;
  late final List<AnimationController> _sectionAnim;
  late final List<Animation<double>> _sectionFade;
  late final List<Animation<Offset>> _sectionSlide;

  @override
  void initState() {
    super.initState();
    _ctrl = GirviReleaseController(
      db: widget.db,
      loan: widget.loan,
      customerName: widget.customerName,
    );

    _penaltyCtrl.text =
        _ctrl.penalty > 0 ? _ctrl.penalty.toStringAsFixed(2) : '';

    _penaltyCtrl.addListener(() => _ctrl.onPenaltyChanged(_penaltyCtrl.text));

    _sectionAnim = List.generate(
        _sectionCount,
        (_) => AnimationController(
            vsync: this, duration: const Duration(milliseconds: 450)));
    _sectionFade = _sectionAnim
        .map((a) => CurvedAnimation(parent: a, curve: Curves.easeInOut))
        .toList();
    _sectionSlide = _sectionAnim
        .map((a) => Tween<Offset>(
                begin: const Offset(0, 0.08), end: Offset.zero)
            .animate(CurvedAnimation(parent: a, curve: Curves.easeOutCubic)))
        .toList();

    for (int i = 0; i < _sectionCount; i++) {
      Future.delayed(Duration(milliseconds: 80 + i * 100), () {
        if (mounted) _sectionAnim[i].forward();
      });
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _penaltyCtrl.dispose();
    _notesCtrl.dispose();
    for (final a in _sectionAnim) {
      a.dispose();
    }
    super.dispose();
  }

  // â”€â”€ ACTIONS â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  Future<void> _onRelease() async {
    final confirmed = await _showConfirmDialog();
    if (!confirmed) return;

    final ok = await _ctrl.processRelease(
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
      releasedBy: await _currentOperatorName(),
    );

    if (ok && mounted) {
      _showSuccess(_ctrl.successMessage ?? GirviStrings.successReleased);
      await Future.delayed(const Duration(milliseconds: 600));
      widget.onReleased?.call();
    } else if (mounted && _ctrl.errorMessage != null) {
      _showError(_ctrl.errorMessage!);
    }
  }

  Future<String> _currentOperatorName() async {
    final profile = await AuthService().getUserDetails();
    return (profile?['name'] as String?)?.trim().isNotEmpty == true
        ? profile!['name'] as String
        : 'Local Operator';
  }

  Future<bool> _showConfirmDialog() async {
    return await showDialog<bool>(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: GirviColors.cardBg,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Row(children: [
              const Icon(GirviIcons.release, color: GirviColors.success),
              const SizedBox(width: 10),
              Text('Confirm Release',
                  style: GoogleFonts.manrope(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: GirviColors.textDark)),
            ]),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    'Release Girvi ticket ${widget.loan.ticketNo} for '
                    '${widget.customerName}?',
                    style: GoogleFonts.inter(
                        fontSize: 13, color: GirviColors.textBody)),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: GirviColors.successBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: GirviColors.successBorder),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Total to Collect:',
                          style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: GirviColors.textDark)),
                      Text('â‚¹ ${_fmt.format(_ctrl.total)}',
                          style: GoogleFonts.manrope(
                              fontSize: 16,
                              fontWeight: FontWeight.w900,
                              color: GirviColors.success)),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text('Cancel',
                    style: GoogleFonts.inter(color: GirviColors.textMuted)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: GirviColors.success,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                ),
                onPressed: () => Navigator.pop(context, true),
                child: Text('Confirm Release',
                    style: GoogleFonts.manrope(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ) ??
        false;
  }

  void _showSuccess(String msg) {
    AppFeedback.show(
      context,
      type: AppFeedbackType.success,
      message: msg,
      duration: const Duration(seconds: 3),
    );
  }

  void _showError(String msg) {
    AppFeedback.show(
      context,
      type: AppFeedbackType.error,
      message: msg,
    );
  }

  Widget _animated(int i, Widget child) => FadeTransition(
        opacity: _sectionFade[i],
        child: SlideTransition(position: _sectionSlide[i], child: child),
      );

  // â”€â”€ BUILD â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  @override
  Widget build(BuildContext context) {
    final loan = widget.loan;

    return Scaffold(
      backgroundColor: GirviColors.bodyBg,
      // NAYA APP BAR CALL
      appBar: GirviReleaseAppBar(
        onBack: () => Navigator.pop(context),
      ),
      body: ListenableBuilder(
        listenable: _ctrl,
        builder: (context, _) {
          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    // â”€â”€ Loan Summary Card â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                    _animated(0, _buildLoanSummaryCard(loan)),
                    const SizedBox(height: 16),

                    // â”€â”€ Settlement Breakdown â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                    _animated(1, _buildSettlementCard()),
                    const SizedBox(height: 16),

                    // â”€â”€ Payment Mode + Notes â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                    _animated(2, _buildPaymentSection()),
                  ]),
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }
}

// â”€â”€ Helper widgets â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  const _DetailRow(this.label, this.value, this.valueColor);

  @override
  Widget build(BuildContext context) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text(label, style: GirviStyles.readOnlyLabel),
          ),
          Expanded(
            child: Text(value,
                style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: valueColor ?? GirviColors.shellTextTitle)),
          ),
        ],
      );
}

class _SettlementLine extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  final IconData icon;

  const _SettlementLine({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final fmt = NumberFormat('#,##,##0.00', 'en_IN');
    return Row(children: [
      Icon(icon, color: color, size: 14),
      const SizedBox(width: 8),
      Expanded(child: Text(label, style: GirviStyles.fieldLabel)),
      Text('â‚¹ ${fmt.format(amount)}',
          style: GoogleFonts.manrope(
              fontSize: 15, fontWeight: FontWeight.w800, color: color)),
    ]);
  }
}

// Reuse payment mode selector widget from new_girvi_screen
class _PaymentModeSelector extends StatelessWidget {
  final GirviPaymentMode selected;
  final void Function(GirviPaymentMode) onChanged;

  const _PaymentModeSelector({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: GirviPaymentMode.values.map((mode) {
          final isSelected = mode == selected;
          return GestureDetector(
            onTap: () => onChanged(mode),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected
                    ? GirviColors.brandGold.withValues(alpha: 0.12)
                    : GirviColors.inputBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected
                      ? GirviColors.brandGold
                      : GirviColors.cardBorder,
                  width: isSelected ? 1.5 : 1.0,
                ),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                if (isSelected)
                  const Icon(GirviIcons.markDone,
                      color: GirviColors.brandGold, size: 14)
                else
                  const Icon(GirviIcons.cash,
                      color: GirviColors.textMuted, size: 14),
                const SizedBox(width: 6),
                Text(mode.displayName,
                    style: GoogleFonts.inter(
                      color: isSelected
                          ? GirviColors.brandGold
                          : GirviColors.textBody,
                      fontSize: 12.5,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                    )),
              ]),
            ),
          );
        }).toList(),
      );
}
