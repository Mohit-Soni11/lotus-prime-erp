part of '../contact_recovery_screen.dart';

class _ContactRecoveryCard extends StatelessWidget {
  final ContactRecoveryCase item;
  final VoidCallback onOpenAccount;
  final VoidCallback? onPrepareNotice;
  final ValueChanged<GirviNoticeAction> onViewNotice;
  final ValueChanged<GirviNoticeAction> onDownloadNotice;
  final ValueChanged<GirviNoticeAction> onPrintNotice;
  final ValueChanged<GirviNoticeAction> onConfirmDelivery;
  final VoidCallback onSettlement;
  final ValueChanged<GirviNoticeAction> onRecordCustomerResponse;
  final VoidCallback onViewCustomerResponses;
  final VoidCallback onViewInvoice;
  final VoidCallback onDownloadInvoice;
  final VoidCallback onViewItemImage;
  final VoidCallback onDownloadItemImage;
  final VoidCallback? onCompleteRecovery;

  const _ContactRecoveryCard({
    required this.item,
    required this.onOpenAccount,
    required this.onPrepareNotice,
    required this.onViewNotice,
    required this.onDownloadNotice,
    required this.onPrintNotice,
    required this.onConfirmDelivery,
    required this.onSettlement,
    required this.onRecordCustomerResponse,
    required this.onViewCustomerResponses,
    required this.onViewInvoice,
    required this.onDownloadInvoice,
    required this.onViewItemImage,
    required this.onDownloadItemImage,
    required this.onCompleteRecovery,
  });

  @override
  Widget build(BuildContext context) {
    final loan = item.loan;
    final dateFmt = DateFormat('dd MMM yyyy');
    final maturity = loan.maturityDate == null
        ? 'Not set'
        : dateFmt.format(loan.maturityDate!);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: GirviColors.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: item.accentColor.withValues(alpha: 0.24)),
        boxShadow: const [
          BoxShadow(
            color: GirviColors.shadowLight,
            blurRadius: 16,
            offset: Offset(0, 5),
          ),
        ],
      ),
      child: Stack(
        children: [
          if (item.recoveryDisposition != null)
            Positioned.fill(
              child: IgnorePointer(
                child: Center(
                  child: Transform.rotate(
                    angle: -0.25,
                    child: Text(
                      item.recoveryDisposition!.dbValue,
                      style: TextStyle(
                        color: GirviColors.success.withValues(alpha: 0.08),
                        fontSize: 68,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 3,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 980;
              final identity =
                  _CaseIdentity(item: item, maturityLabel: maturity);
              final amounts = _CaseAmounts(item: item);
              final documentActions = _CaseDocumentActions(
                item: item,
                onViewInvoice: onViewInvoice,
                onDownloadInvoice: onDownloadInvoice,
                onViewItemImage: onViewItemImage,
                onDownloadItemImage: onDownloadItemImage,
              );
              final notices = _NoticeDocumentStrip(
                item: item,
                onViewNotice: onViewNotice,
                onDownloadNotice: onDownloadNotice,
                onPrintNotice: onPrintNotice,
                onConfirmDelivery: onConfirmDelivery,
                onSettlement: onSettlement,
                onRecordCustomerResponse: onRecordCustomerResponse,
                onViewCustomerResponses: onViewCustomerResponses,
              );
              final actions = _CaseActions(
                item: item,
                onOpenAccount: onOpenAccount,
                onPrepareNotice: onPrepareNotice,
                onCompleteRecovery: onCompleteRecovery,
              );

              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    identity,
                    const SizedBox(height: 12),
                    amounts,
                    const SizedBox(height: 12),
                    documentActions,
                    const SizedBox(height: 12),
                    notices,
                    const SizedBox(height: 12),
                    actions,
                  ],
                );
              }

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: identity),
                  const SizedBox(width: 16),
                  Expanded(
                    flex: 8,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        amounts,
                        const SizedBox(height: 10),
                        documentActions,
                        const SizedBox(height: 10),
                        notices,
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  SizedBox(width: 190, child: actions),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _CaseDocumentActions extends StatelessWidget {
  final ContactRecoveryCase item;
  final VoidCallback onViewInvoice;
  final VoidCallback onDownloadInvoice;
  final VoidCallback onViewItemImage;
  final VoidCallback onDownloadItemImage;

  const _CaseDocumentActions({
    required this.item,
    required this.onViewInvoice,
    required this.onDownloadInvoice,
    required this.onViewItemImage,
    required this.onDownloadItemImage,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = item.itemPhotoPaths.any((path) {
      final cleanPath = path.trim();
      return cleanPath.isNotEmpty && File(cleanPath).existsSync();
    });

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: GirviColors.cardBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 520;
          final buttons = [
            _DocumentActionButton(
              icon: Icons.visibility_rounded,
              label: 'View PDF',
              color: GirviColors.info,
              onTap: onViewInvoice,
            ),
            _DocumentActionButton(
              icon: Icons.download_rounded,
              label: 'Save PDF',
              color: GirviColors.brandGold,
              onTap: onDownloadInvoice,
            ),
            if (hasImage)
              _DocumentActionButton(
                icon: Icons.image_rounded,
                label: 'View Image',
                color: GirviColors.success,
                onTap: onViewItemImage,
              ),
            if (hasImage)
              _DocumentActionButton(
                icon: Icons.file_download_rounded,
                label: 'Save Image',
                color: GirviColors.textDark,
                onTap: onDownloadItemImage,
              ),
          ];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: GirviColors.info.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: GirviColors.info.withValues(alpha: 0.20),
                      ),
                    ),
                    child: const Icon(
                      Icons.folder_copy_rounded,
                      size: 16,
                      color: GirviColors.info,
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Account Documents',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GirviStyles.caption.copyWith(
                        color: GirviColors.textDark,
                        fontSize: 12.8,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  if (!hasImage)
                    Text(
                      'No item image',
                      style: GirviStyles.caption.copyWith(
                        color: GirviColors.textMuted,
                        fontSize: 12.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (compact)
                Column(
                  children: [
                    for (var index = 0; index < buttons.length; index++) ...[
                      if (index > 0) const SizedBox(height: 8),
                      buttons[index],
                    ],
                  ],
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: buttons
                      .map(
                        (button) => SizedBox(
                          width: hasImage ? 132 : 150,
                          child: button,
                        ),
                      )
                      .toList(),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _DocumentActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _DocumentActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 38,
      child: OutlinedButton.icon(
        onPressed: onTap,
        icon: Icon(icon, size: 15),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          backgroundColor: Colors.white,
          side: BorderSide(color: color.withValues(alpha: 0.28)),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          textStyle: GoogleFonts.inter(
            fontSize: 12.2,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}
