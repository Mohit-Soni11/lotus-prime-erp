part of 'pos_hold_list_dialog.dart';

// ==========================================
// ANIMATED HOLD CARD WIDGET
// ==========================================
class _AnimatedHoldCard extends StatefulWidget {
  final PosHoldBillModel hold;
  final int index;
  final bool isDeleting;
  final VoidCallback onResume;
  final VoidCallback onDelete;

  const _AnimatedHoldCard({
    super.key,
    required this.hold,
    required this.index,
    required this.isDeleting,
    required this.onResume,
    required this.onDelete,
  });

  @override
  State<_AnimatedHoldCard> createState() => _AnimatedHoldCardState();
}

class _AnimatedHoldCardState extends State<_AnimatedHoldCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _fade;
  late Animation<Offset> _slide;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 380 + widget.index * 60),
    );
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0.05, 0), end: Offset.zero)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 250),
          opacity: widget.isDeleting ? 0.0 : 1.0,
          child: AnimatedScale(
            duration: const Duration(milliseconds: 250),
            scale: widget.isDeleting ? 0.96 : 1.0,
            child: MouseRegion(
              onEnter: (_) => setState(() => _isHovered = true),
              onExit: (_) => setState(() => _isHovered = false),
              child: _buildCard(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard() {
    final hold = widget.hold;
    final String formattedTime = DateFormat('hh:mm a').format(hold.holdTime);
    final String formattedDate = DateFormat('d MMM').format(hold.holdTime);
    final String displayName =
        hold.customerName.isEmpty ? "Walk-in Customer" : hold.customerName;
    final bool hasPhone = hold.customerMobile.isNotEmpty;
    final bool isWalkIn = hold.customerName.isEmpty;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: SalesPosColors.bodyPanelBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: _isHovered
                ? SalesPosColors.brandGold.withValues(alpha: 0.5)
                : SalesPosColors.bodyBorder,
            width: 1.5),
        boxShadow: [
          BoxShadow(
            color: _isHovered
                ? SalesPosColors.brandGold.withValues(alpha: 0.1)
                : Colors.black.withValues(alpha: 0.10),
            blurRadius: _isHovered ? 12 : 8,
            offset: Offset(0, _isHovered ? 5 : 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildTimeStrip(formattedTime, formattedDate),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 13, 12, 13),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isWalkIn
                                  ? SalesPosColors.bodyTextMuted.withValues(
                                      alpha: 0.12) // Uses muted body text.
                                  : SalesPosColors.brandGold
                                      .withValues(alpha: 0.15),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                isWalkIn ? "?" : displayName[0].toUpperCase(),
                                style: TextStyle(
                                  color: isWalkIn
                                      ? SalesPosColors.bodyTextMain
                                      : SalesPosColors
                                          .brandGold, // Uses primary body text.
                                  fontWeight: FontWeight.w900,
                                  fontSize: SalesPosStyles.fontValue,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: SalesPosColors
                                        .bodyTextMain, // Uses primary title color.
                                    fontWeight: FontWeight.w900,
                                    fontSize: SalesPosStyles.fontValue,
                                  ),
                                ),
                                if (hasPhone)
                                  Text(
                                    hold.customerMobile,
                                    // Made phone number strictly dark/black
                                    style: const TextStyle(
                                        color: Colors.black87,
                                        fontSize: SalesPosStyles.fontLabel,
                                        fontWeight: FontWeight.w700),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          // Item count pill colors explicitly set to dark body text
                          _buildStatPill(
                            icon: Icons.shopping_bag_outlined,
                            label:
                                "${hold.totalItems} item${hold.totalItems == 1 ? '' : 's'}",
                            bgColor: SalesPosColors.bodyBg,
                            textColor: SalesPosColors.bodyTextMain,
                            iconColor: SalesPosColors.bodyTextMain,
                          ),
                          const SizedBox(width: 8),
                          _buildStatPill(
                            icon: Icons.currency_rupee_rounded,
                            label: hold.grandTotal.toStringAsFixed(0),
                            bgColor:
                                SalesPosColors.success.withValues(alpha: 0.10),
                            textColor: SalesPosColors.success,
                            iconColor: SalesPosColors.success,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              _buildActionColumn(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimeStrip(String time, String date) {
    return Container(
      width: 65,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            SalesPosColors.brandGold.withValues(alpha: 0.18),
            SalesPosColors.brandGold.withValues(alpha: 0.07),
          ],
        ),
        border: const Border(
            right: BorderSide(color: SalesPosColors.bodyBorder, width: 1.5)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.access_time_rounded,
              color: SalesPosColors.brandGold, size: 18),
          const SizedBox(height: 6),
          Text(
            time,
            textAlign: TextAlign.center,
            style: const TextStyle(
                color: SalesPosColors.brandGold,
                fontSize: SalesPosStyles.fontCaption,
                fontWeight: FontWeight.w900,
                height: 1.3),
          ),
          const SizedBox(height: 3),
          // Date is now bold and dark
          Text(date,
              style: const TextStyle(
                  color: SalesPosColors.bodyTextMain,
                  fontSize: SalesPosStyles.fontCaption,
                  fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _buildStatPill({
    required IconData icon,
    required String label,
    required Color bgColor,
    required Color textColor,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
        border:
            Border.all(color: SalesPosColors.bodyBorder.withValues(alpha: 0.6)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: iconColor),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontSize: SalesPosStyles.fontLabel,
                  color: textColor,
                  fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _buildActionColumn() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 10, 10, 6),
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: SalesPosColors.brandGold,
              foregroundColor: Colors.black,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              minimumSize: Size.zero,
              elevation: _isHovered ? 4 : 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.play_arrow_rounded, size: 18),
            label: const Text("RESUME",
                style: TextStyle(
                    fontSize: SalesPosStyles.fontCaption,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0)),
            onPressed: widget.onResume,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(0, 0, 10, 10),
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: SalesPosColors.danger,
              side: BorderSide(
                  color: SalesPosColors.danger.withValues(alpha: 0.70),
                  width: 1.5),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              minimumSize: Size.zero,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8)),
            ),
            icon: const Icon(Icons.delete_outline_rounded, size: 16),
            label: const Text("DISCARD",
                style: TextStyle(
                    fontSize: SalesPosStyles.fontCaption,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0)),
            onPressed: widget.onDelete,
          ),
        ),
      ],
    );
  }
}

class _GoldDivider extends StatelessWidget {
  const _GoldDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 2.0,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          SalesPosColors.brandGold.withValues(alpha: 0.03),
          SalesPosColors.brandGold.withValues(alpha: 0.40),
          SalesPosColors.brandGold.withValues(alpha: 0.03),
        ]),
      ),
    );
  }
}
