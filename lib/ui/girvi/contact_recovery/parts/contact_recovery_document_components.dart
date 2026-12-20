part of '../contact_recovery_screen.dart';

class _NoticeDocumentStrip extends StatelessWidget {
  final ContactRecoveryCase item;
  final ValueChanged<GirviNoticeAction> onViewNotice;
  final ValueChanged<GirviNoticeAction> onDownloadNotice;
  final ValueChanged<GirviNoticeAction> onPrintNotice;
  final ValueChanged<GirviNoticeAction> onConfirmDelivery;
  final VoidCallback onSettlement;
  final ValueChanged<GirviNoticeAction> onRecordCustomerResponse;
  final VoidCallback onViewCustomerResponses;

  const _NoticeDocumentStrip({
    required this.item,
    required this.onViewNotice,
    required this.onDownloadNotice,
    required this.onPrintNotice,
    required this.onConfirmDelivery,
    required this.onSettlement,
    required this.onRecordCustomerResponse,
    required this.onViewCustomerResponses,
  });

  @override
  Widget build(BuildContext context) {
    final activeNotice = item.formalNoticeAction;
    final earlierNotices = item.earlierFormalNoticeActions;
    Widget noticeCard(GirviNoticeAction action) {
      final responses = item.responsesForNotice(action);
      final approvedText = item
              .documentsForNoticeAction(action.id)
              .where((document) =>
                  document.language == GirviNoticeLanguage.english)
              .firstOrNull
              ?.noticeText ??
          action.noticeText;
      final needsNewApproval = approvedText != null &&
          NoticeStatementData.parse(
            approvedText,
            GirviNoticeLanguage.english,
          ).isSimple &&
          GirviLoanModel.chargeableMonthsBetween(
                item.loan.startDate,
                item.loan.releaseDate ?? item.now,
              ) >
              GirviLoanModel.compoundCycleMonths;
      return _NoticeDocumentCard(
        action: action,
        needsNewApproval: action.id == activeNotice?.id && needsNewApproval,
        latestProof: item.latestDeliveryProofForNotice(action),
        latestPdfActivity: item.latestPdfActivityForNotice(action),
        latestResponse: responses.isEmpty ? null : responses.first,
        onView: () => onViewNotice(action),
        onDownload: () => onDownloadNotice(action),
        onPrint: () => onPrintNotice(action),
        onConfirmDelivery: action.id == activeNotice?.id &&
                item.latestDeliveryProofForNotice(action) == null &&
                !needsNewApproval
            ? () => onConfirmDelivery(action)
            : null,
        onSettlement: onSettlement,
        onRecordResponse: item.latestDeliveryProofForNotice(action) == null
            ? null
            : () => onRecordCustomerResponse(action),
      );
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: GirviColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Notice Documents',
                  style: GirviStyles.caption.copyWith(
                    color: GirviColors.textDark,
                    fontSize: 12.8,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              if (item.recoveryNoticeAction != null ||
                  item.responseTimeline.isNotEmpty)
                TextButton.icon(
                  onPressed: onViewCustomerResponses,
                  icon: const Icon(Icons.history_rounded, size: 16),
                  label: const Text('Response timeline'),
                  style: TextButton.styleFrom(
                    foregroundColor: GirviColors.info,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: GirviStyles.caption.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              if (item.recoveryNoticeAction != null)
                _NoticeCountBadge(label: item.noticeStatusLabel),
            ],
          ),
          const SizedBox(height: 9),
          if (activeNotice != null)
            Align(
                alignment: Alignment.centerLeft,
                child: noticeCard(activeNotice))
          else
            const _NoNoticeDocuments(),
          if (earlierNotices.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('Earlier notice records (${earlierNotices.length})',
                  style: GirviStyles.caption),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: earlierNotices.map(noticeCard).toList()),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _NoticeCountBadge extends StatelessWidget {
  final String label;

  const _NoticeCountBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: GirviColors.brandGold.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border:
            Border.all(color: GirviColors.brandGold.withValues(alpha: 0.28)),
      ),
      child: Text(
        label,
        style: GirviStyles.caption.copyWith(
          color: GirviColors.brandGold,
          fontSize: 12.5,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _NoNoticeDocuments extends StatelessWidget {
  const _NoNoticeDocuments();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 42,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: GirviColors.cardBorder),
      ),
      child: Text(
        'No notice document has been prepared yet.',
        style: GirviStyles.caption.copyWith(
          color: GirviColors.textDark,
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
