part of '../../contact_recovery_screen.dart';

class _NoticeDocumentCard extends StatelessWidget {
  final GirviNoticeAction action;
  final bool needsNewApproval;
  final GirviNoticeAction? latestProof;
  final GirviNoticeAction? latestPdfActivity;
  final GirviCustomerResponse? latestResponse;
  final VoidCallback onView;
  final VoidCallback onDownload;
  final VoidCallback onPrint;
  final VoidCallback? onConfirmDelivery;
  final VoidCallback onSettlement;
  final VoidCallback? onRecordResponse;

  const _NoticeDocumentCard({
    required this.action,
    required this.needsNewApproval,
    required this.latestProof,
    required this.latestPdfActivity,
    required this.latestResponse,
    required this.onView,
    required this.onDownload,
    required this.onPrint,
    required this.onConfirmDelivery,
    required this.onSettlement,
    required this.onRecordResponse,
  });

  @override
  Widget build(BuildContext context) {
    final noticeLabel = action.noticeLabel;
    final timestamp =
        DateFormat('dd MMM yyyy, hh:mm a').format(action.actionAt);
    final proof = latestProof;
    final response = latestResponse;
    final proofTimestamp = proof == null
        ? null
        : DateFormat('dd MMM yyyy, hh:mm a')
            .format(proof.deliveredAt ?? proof.actionAt);
    final activityStatus = switch (latestPdfActivity?.actionType) {
      GirviNoticeActionTypes.noticePdfShared =>
        'WhatsApp share opened. Delivery not confirmed.',
      GirviNoticeActionTypes.noticePdfPrinted =>
        'Sent to printer. Delivery not confirmed.',
      GirviNoticeActionTypes.noticePdfSaved =>
        'PDF downloaded. Delivery not confirmed.',
      _ => 'Notice prepared. PDF not issued yet.',
    };
    const color = GirviColors.info;

    return InkWell(
      onTap: onView,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 260,
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: color.withValues(alpha: 0.28)),
          boxShadow: const [
            BoxShadow(
              color: GirviColors.shadowLight,
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: color.withValues(alpha: 0.24)),
                  ),
                  child: Text(
                    'N',
                    style: GoogleFonts.inter(
                      color: color,
                      fontSize: 12.3,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    noticeLabel,
                    style: GirviStyles.caption.copyWith(
                      color: GirviColors.textDark,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (needsNewApproval) ...[
              Text(
                'Compound Interest applies now. Prepare a corrected notice before Save or Print.',
                style: GirviStyles.caption.copyWith(
                  color: GirviColors.warning,
                  fontSize: 11.8,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              'Prepared $timestamp',
              style: GirviStyles.caption.copyWith(
                color: GirviColors.textDark,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              decoration: BoxDecoration(
                color: proof == null
                    ? GirviColors.warningBg.withValues(alpha: 0.45)
                    : GirviColors.successBg.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: proof == null
                      ? GirviColors.warning.withValues(alpha: 0.24)
                      : GirviColors.success.withValues(alpha: 0.25),
                ),
              ),
              child: Text(
                proof == null
                    ? activityStatus
                    : '${proof.deliveryProofLabel} - $proofTimestamp',
                style: GirviStyles.caption.copyWith(
                  color: GirviColors.textDark,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (latestPdfActivity != null) ...[
              const SizedBox(height: 5),
              Text(
                latestPdfActivity!.displayLabel,
                style: GirviStyles.caption.copyWith(
                  color: GirviColors.textMuted,
                  fontSize: 11.7,
                ),
              ),
            ],
            const SizedBox(height: 6),
            _CustomerResponseStatus(
              response: response,
              onRecordResponse: onRecordResponse,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _MiniNoticeAction(
                    label: 'View',
                    icon: Icons.visibility_outlined,
                    onTap: onView,
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: _MiniNoticeAction(
                    label: 'Save',
                    icon: Icons.download_rounded,
                    onTap: onDownload,
                  ),
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: _MiniNoticeAction(
                    label: 'Print',
                    icon: Icons.print_rounded,
                    onTap: onPrint,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 7),
            if (onConfirmDelivery != null && latestPdfActivity != null) ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: onConfirmDelivery,
                  icon: const Icon(Icons.verified_outlined, size: 16),
                  label: const Text('Confirm Delivery'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: GirviColors.successText,
                    backgroundColor: const Color(0xFFECFDF5),
                    side: const BorderSide(color: GirviColors.successText),
                    textStyle: GoogleFonts.inter(
                      fontWeight: FontWeight.w900,
                      fontSize: 12.5,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ),
              const SizedBox(height: 7),
            ],
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: onSettlement,
                icon:
                    const Icon(Icons.account_balance_wallet_outlined, size: 16),
                label: const Text('Settlement'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: GirviColors.shellBg,
                  backgroundColor: const Color(0xFFEFF6FF),
                  side: const BorderSide(color: GirviColors.info),
                  textStyle: GoogleFonts.inter(
                    fontWeight: FontWeight.w900,
                    fontSize: 12.5,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomerResponseStatus extends StatelessWidget {
  final GirviCustomerResponse? response;
  final VoidCallback? onRecordResponse;

  const _CustomerResponseStatus({
    required this.response,
    required this.onRecordResponse,
  });

  @override
  Widget build(BuildContext context) {
    final value = response;
    final color = value == null
        ? GirviColors.textMuted
        : value.status == GirviPromiseStatus.open
            ? GirviColors.warning
            : value.status == GirviPromiseStatus.missed
                ? GirviColors.danger
                : GirviColors.success;
    final label = value == null
        ? onRecordResponse == null
            ? 'Confirm delivery to record a response'
            : 'Customer response pending'
        : value.requiresFollowUpDate
            ? '${value.status.label}: ${value.kind.label}'
            : value.kind.label;
    return InkWell(
      onTap: onRecordResponse,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: color.withValues(alpha: 0.22)),
        ),
        child: Row(
          children: [
            Icon(Icons.forum_outlined, size: 13, color: color),
            const SizedBox(width: 5),
            Expanded(
              child: Text(
                label,
                style: GirviStyles.caption.copyWith(
                  color: GirviColors.textDark,
                  fontSize: 11.4,
                  fontWeight: FontWeight.w800,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Icon(Icons.add_rounded, size: 15, color: color),
          ],
        ),
      ),
    );
  }
}

class _MiniNoticeAction extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _MiniNoticeAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: label == 'Save' ? 'Download PDF' : '$label notice',
      waitDuration: const Duration(milliseconds: 450),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(7),
        child: Container(
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: GirviColors.bodyBg,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: GirviColors.cardBorder),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 13, color: GirviColors.textDark),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  label,
                  style: GirviStyles.caption.copyWith(
                    color: GirviColors.textDark,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
