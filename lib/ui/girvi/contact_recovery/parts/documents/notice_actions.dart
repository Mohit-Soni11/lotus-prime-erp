part of '../../contact_recovery_screen.dart';

class _NoticePreviewLine {
  const _NoticePreviewLine({
    required this.label,
    required this.value,
    required this.isParagraph,
    required this.isSectionHeading,
  });

  final String label;
  final String value;
  final bool isParagraph;
  final bool isSectionHeading;

  factory _NoticePreviewLine.parse(String line) {
    final separator = line.indexOf(':');
    if (separator <= 0) {
      return _NoticePreviewLine(
        label: '',
        value: line,
        isParagraph: !_sectionHeadings.contains(line),
        isSectionHeading: _sectionHeadings.contains(line),
      );
    }
    return _NoticePreviewLine(
      label: line.substring(0, separator).trim(),
      value: line.substring(separator + 1).trim(),
      isParagraph: false,
      isSectionHeading: false,
    );
  }

  static const _sectionHeadings = {
    'Pledge Account and Duration',
    'Simple Interest Breakdown',
    'Compound Interest Breakdown',
    'Payments and Adjustments',
    'Payments Received',
    'Previous Contact and Customer Response',
    'Final Outstanding Summary',
    'Account Summary',
    'Required Action',
    'साधारण ब्याज विवरण',
    'चक्रवृद्धि ब्याज विवरण',
    'गिरवी खाता और अवधि',
    'भुगतान और समायोजन',
    'पूर्व संपर्क और ग्राहक प्रतिक्रिया',
    'अंतिम बकाया सारांश',
    'खाते का सारांश',
    'आवश्यक कार्रवाई',
  };
}

class _CaseActions extends StatelessWidget {
  final ContactRecoveryCase item;
  final VoidCallback onOpenAccount;
  final VoidCallback? onPrepareNotice;
  final VoidCallback? onCompleteRecovery;

  const _CaseActions({
    required this.item,
    required this.onOpenAccount,
    required this.onPrepareNotice,
    required this.onCompleteRecovery,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _ActionButton(
          label: 'View Account',
          color: GirviColors.shellBg,
          onTap: onOpenAccount,
        ),
        if (item.stage == ContactRecoveryStage.noticeRequired ||
            (item.stage == ContactRecoveryStage.noticePending &&
                onCompleteRecovery == null)) ...[
          const SizedBox(height: 8),
          _ActionButton(
            label: item.stage == ContactRecoveryStage.noticeRequired
                ? 'Prepare Notice'
                : 'Await Response Deadline',
            color: GirviColors.warning,
            onTap: _primaryAction,
          ),
        ],
        if (item.requiresCorrectedFormalNotice && onPrepareNotice != null) ...[
          const SizedBox(height: 8),
          _ActionButton(
            label: 'Prepare Corrected Notice',
            color: GirviColors.warning,
            onTap: onPrepareNotice!,
          ),
        ],
        if (onCompleteRecovery != null) ...[
          const SizedBox(height: 8),
          _ActionButton(
            label: 'Complete Item Recovery',
            color: GirviColors.danger,
            onTap: onCompleteRecovery!,
          ),
        ],
        if (item.stage == ContactRecoveryStage.noticePending ||
            item.stage == ContactRecoveryStage.disposalReady) ...[
          const SizedBox(height: 10),
          Text(
            item.stageDescription,
            style: GirviStyles.caption.copyWith(
              color: GirviColors.textMuted,
              fontSize: 12.1,
              height: 1.35,
            ),
            maxLines: 5,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }

  VoidCallback? get _primaryAction {
    switch (item.stage) {
      case ContactRecoveryStage.noticeRequired:
        return onPrepareNotice;
      case ContactRecoveryStage.noticePending:
        return null;
      case ContactRecoveryStage.disposalReady:
      case ContactRecoveryStage.recoveryInProgress:
      case ContactRecoveryStage.settled:
        return null;
    }
  }
}

class _StageBadge extends StatelessWidget {
  final ContactRecoveryCase item;

  const _StageBadge({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: item.accentBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: item.accentColor.withValues(alpha: 0.38)),
      ),
      child: Text(
        item.stageLabel,
        style: GirviStyles.statusBadge.copyWith(color: item.accentColor),
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final String label;
  final String value;

  const _InfoPill({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: GirviColors.bodyBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: GirviColors.cardBorder),
      ),
      child: RichText(
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        text: TextSpan(
          children: [
            TextSpan(
              text: '$label ',
              style: GirviStyles.caption.copyWith(
                fontSize: 12.5,
                color: GirviColors.textHint,
              ),
            ),
            TextSpan(
              text: value,
              style: GirviStyles.caption.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmountTile extends StatelessWidget {
  final String label;
  final String value;
  final Color accent;
  final bool emphasis;

  const _AmountTile({
    required this.label,
    required this.value,
    this.accent = GirviColors.textDark,
    this.emphasis = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 78,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: emphasis
            ? GirviColors.danger.withValues(alpha: 0.06)
            : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: emphasis
              ? GirviColors.danger.withValues(alpha: 0.20)
              : GirviColors.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: GirviStyles.caption.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: GoogleFonts.manrope(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: accent,
              ),
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback? onTap;

  const _ActionButton({
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 38,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled ? color : GirviColors.inputBgLocked,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: enabled ? color : GirviColors.cardBorder,
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.inter(
            color: enabled ? Colors.white : GirviColors.textDark,
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}

class _PreviewTitleBadge extends StatelessWidget {
  final String title;
  final String subtitle;

  const _PreviewTitleBadge({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black.withValues(alpha: 0.58),
      borderRadius: BorderRadius.circular(999),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.visibility_rounded,
              color: Colors.white,
              size: 17,
            ),
            const SizedBox(width: 8),
            Text(
              '$title | $subtitle',
              style: GoogleFonts.inter(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
