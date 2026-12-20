part of 'return_reversal_document_status_card.dart';

class _DocumentContent extends StatefulWidget {
  final ReturnReversalSourceDocument? sourceDocument;
  final String primaryLabel;

  const _DocumentContent({
    required this.sourceDocument,
    required this.primaryLabel,
  });

  @override
  State<_DocumentContent> createState() => _DocumentContentState();
}

class _DocumentContentState extends State<_DocumentContent> {
  late final DateCardLogic _dateLogic;

  @override
  void initState() {
    super.initState();
    _dateLogic = DateCardLogic()..init();
  }

  @override
  void dispose() {
    _dateLogic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 780;
        final sourceDocumentBlock = _SourceDocumentBlock(
          sourceDocument: widget.sourceDocument,
          primaryLabel: widget.primaryLabel,
          compact: compact,
        );

        if (compact) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              sourceDocumentBlock,
              const SizedBox(height: 14),
              StreamBuilder<DateCardModel>(
                stream: _dateLogic.timeStream,
                initialData: _dateLogic.initialData,
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const SizedBox.shrink();
                  }
                  return _DateTimeChipGroup(data: snapshot.data!);
                },
              ),
            ],
          );
        }

        return SizedBox(
          height: 52,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              sourceDocumentBlock,
              const SizedBox(width: 24),
              const _VerticalRule(),
              const SizedBox(width: 20),
              StreamBuilder<DateCardModel>(
                stream: _dateLogic.timeStream,
                initialData: _dateLogic.initialData,
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const SizedBox.shrink();
                  }
                  return _DateTimeChipGroup(data: snapshot.data!);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SourceDocumentBlock extends StatelessWidget {
  final ReturnReversalSourceDocument? sourceDocument;
  final String primaryLabel;
  final bool compact;

  const _SourceDocumentBlock({
    required this.sourceDocument,
    required this.primaryLabel,
    required this.compact,
  });

  String get _primaryValue => sourceDocument?.documentNo ?? 'NOT SELECTED';

  @override
  Widget build(BuildContext context) {
    if (compact) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _DocumentIconBox(),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DocumentNumberBlock(label: primaryLabel, value: _primaryValue),
              ],
            ),
          ),
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const _DocumentIconBox(),
        const SizedBox(width: 16),
        _DocumentNumberBlock(label: primaryLabel, value: _primaryValue),
      ],
    );
  }
}

class _DocumentIconBox extends StatelessWidget {
  const _DocumentIconBox();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: ReturnReversalDesignTokens.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: ReturnReversalDesignTokens.accent.withValues(alpha: 0.25),
        ),
      ),
      child: const Icon(
        Icons.manage_search_rounded,
        color: ReturnReversalDesignTokens.accent,
        size: 24,
      ),
    );
  }
}

class _DocumentNumberBlock extends StatelessWidget {
  final String label;
  final String value;

  const _DocumentNumberBlock({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.4,
            color: ReturnReversalDesignTokens.textPrimary,
            height: 1,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: ReturnReversalDesignTokens.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.4,
            height: 1,
          ),
        ),
      ],
    );
  }
}

class _VerticalRule extends StatelessWidget {
  const _VerticalRule();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 34,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            ReturnReversalDesignTokens.border,
            Colors.transparent,
          ],
        ),
      ),
    );
  }
}

class _DateTimeChipGroup extends StatelessWidget {
  final DateCardModel data;

  const _DateTimeChipGroup({required this.data});

  @override
  Widget build(BuildContext context) {
    final parts = data.time.split(':');
    final cleanTime =
        parts.length >= 2 ? '${parts[0]} : ${parts[1]}' : data.time;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        _DocumentChip(
          icon: PurchaseEntryIcons.calendarDate,
          iconColor: ReturnReversalDesignTokens.textPrimary,
          label: 'DATE',
          value: data.date.toUpperCase(),
          valueColor: ReturnReversalDesignTokens.textPrimary,
          fontSize: 14,
          background: ReturnReversalDesignTokens.background,
          border: ReturnReversalDesignTokens.border,
        ),
        _DocumentChip(
          icon: PurchaseEntryIcons.clockTime,
          iconColor: PurchaseEntryColors.success,
          label: 'TIME',
          value: cleanTime,
          valueColor: PurchaseEntryColors.success,
          fontSize: 14,
          background: PurchaseEntryColors.success.withValues(alpha: 0.07),
          border: PurchaseEntryColors.success.withValues(alpha: 0.25),
        ),
      ],
    );
  }
}

class _DocumentChip extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final Color valueColor;
  final double fontSize;
  final Color background;
  final Color border;

  const _DocumentChip({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.valueColor,
    required this.fontSize,
    required this.background,
    required this.border,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Icon(icon, color: iconColor, size: 14),
          ),
          const SizedBox(width: 10),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: ReturnReversalDesignTokens.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  color: valueColor,
                  fontSize: fontSize,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.3,
                  height: 1,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
