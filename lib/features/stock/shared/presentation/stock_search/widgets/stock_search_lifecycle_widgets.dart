part of '../stock_search_screen.dart';

class _StockLifecycleActionSection extends StatefulWidget {
  final StockSearchResult item;
  final VoidCallback? onChanged;

  const _StockLifecycleActionSection({
    required this.item,
    this.onChanged,
  });

  @override
  State<_StockLifecycleActionSection> createState() =>
      _StockLifecycleActionSectionState();
}

class _StockLifecycleActionSectionState
    extends State<_StockLifecycleActionSection> {
  late final StockLifecycleController _controller;
  late final StockSaleRestoreController _saleRestoreController;
  bool _isWorking = false;

  @override
  void initState() {
    super.initState();
    _controller = StockLifecycleController.standard();
    _saleRestoreController = StockSaleRestoreController.standard();
  }

  @override
  Widget build(BuildContext context) {
    final actions = _controller.actionsFor(widget.item);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFAF7EF),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: InvColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const _SectionIcon(
                icon: Icons.admin_panel_settings_rounded,
                accent: InvColors.brandGold,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Stock Status Control',
                      style: InvStyles.sectionTitle.copyWith(fontSize: 16),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Every status change requires a reason and is stored in the unit audit trail.',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: InvColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (widget.item.isSold)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _UnitMovementMessage(
                  icon: Icons.lock_rounded,
                  title: 'Sold Stock Is Locked',
                  message:
                      'Use controlled restore only when this sale stock needs to return into available inventory.',
                ),
                const SizedBox(height: 10),
                _LifecycleActionButton(
                  action: const StockLifecycleAction(
                    label: 'Restore To Inventory',
                    targetStatus: 'Available',
                    reasonHint:
                        'Enter sale return number, customer note or restore reason.',
                  ),
                  busy: _isWorking,
                  onTap: _confirmAndRestoreSale,
                ),
              ],
            )
          else if (actions.isEmpty)
            const _UnitMovementMessage(
              icon: Icons.info_outline_rounded,
              title: 'No Status Action Available',
              message: 'This stock unit does not allow a direct status change.',
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final action in actions)
                  _LifecycleActionButton(
                    action: action,
                    busy: _isWorking,
                    onTap: () => _confirmAndApply(action),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _confirmAndApply(StockLifecycleAction action) async {
    final reason = await _showLifecycleReasonDialog(
      context,
      action: action,
      item: widget.item,
    );
    if (reason == null || reason.trim().isEmpty || !mounted) return;
    setState(() => _isWorking = true);
    final navigator = Navigator.of(context);
    final messenger = AppNoticeMessenger.of(context);
    try {
      await _controller.applyAction(
        item: widget.item,
        action: action,
        reason: reason,
      );
      widget.onChanged?.call();
      if (!mounted) return;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text('Stock status updated to ${action.targetStatus}.'),
            behavior: SnackBarBehavior.floating,
            backgroundColor: InvColors.shellPanelBg,
          ),
        );
      navigator.pop();
    } catch (error) {
      if (!mounted) return;
      _showActionNotice(context, 'Status update failed: $error');
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _confirmAndRestoreSale() async {
    const action = StockLifecycleAction(
      label: 'Restore To Inventory',
      targetStatus: 'Available',
      reasonHint: 'Enter sale return number, customer note or restore reason.',
    );
    final reason = await _showLifecycleReasonDialog(
      context,
      action: action,
      item: widget.item,
    );
    if (reason == null || reason.trim().isEmpty || !mounted) return;
    setState(() => _isWorking = true);
    final navigator = Navigator.of(context);
    final messenger = AppNoticeMessenger.of(context);
    try {
      final result = await _saleRestoreController.restoreToInventory(
        item: widget.item,
        reason: reason,
      );
      widget.onChanged?.call();
      if (!mounted) return;
      final source = result.sourceNumber.trim();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              source.isEmpty
                  ? 'Stock restored to inventory.'
                  : 'Stock restored from sale $source.',
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: InvColors.shellPanelBg,
          ),
        );
      navigator.pop();
    } catch (error) {
      if (!mounted) return;
      _showActionNotice(context, 'Sale restore failed: $error');
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }
}

class _LifecycleActionButton extends StatelessWidget {
  final StockLifecycleAction action;
  final bool busy;
  final VoidCallback onTap;

  const _LifecycleActionButton({
    required this.action,
    required this.busy,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = action.danger ? InvColors.danger : InvColors.brandGold;
    return InkWell(
      onTap: busy ? null : onTap,
      borderRadius: BorderRadius.circular(13),
      child: Opacity(
        opacity: busy ? 0.55 : 1,
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 13),
          decoration: BoxDecoration(
            color: action.danger ? const Color(0xFFFFF7F7) : Colors.white,
            borderRadius: BorderRadius.circular(13),
            border: Border.all(color: color.withValues(alpha: 0.42)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                action.danger
                    ? Icons.warning_amber_rounded
                    : Icons.task_alt_rounded,
                size: 18,
                color: color,
              ),
              const SizedBox(width: 8),
              Text(
                action.label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: action.danger ? InvColors.danger : InvColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<String?> _showLifecycleReasonDialog(
  BuildContext context, {
  required StockLifecycleAction action,
  required StockSearchResult item,
}) async {
  final controller = TextEditingController();
  return showDialog<String>(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          action.label,
          style: GoogleFonts.inter(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: InvColors.textDark,
          ),
        ),
        content: SizedBox(
          width: 460,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${item.displayName} will move from ${item.status} to ${action.targetStatus}.',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: InvColors.textBody,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                autofocus: true,
                maxLines: 3,
                minLines: 3,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: InvColors.textDark,
                ),
                decoration: InputDecoration(
                  hintText: action.reasonHint,
                  hintStyle: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: InvColors.textHint,
                  ),
                  filled: true,
                  fillColor: const Color(0xFFFAF7EF),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: InvColors.cardBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(
                        color: InvColors.brandGold, width: 1.4),
                  ),
                ),
              ),
            ],
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(18, 0, 18, 16),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(fontWeight: FontWeight.w900),
            ),
          ),
          ElevatedButton.icon(
            onPressed: () {
              final reason = controller.text.trim();
              if (reason.length < 3) return;
              Navigator.of(context).pop(reason);
            },
            icon: const Icon(Icons.save_rounded, size: 18),
            label: const Text('Save Status'),
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  action.danger ? InvColors.danger : InvColors.brandGold,
              foregroundColor: Colors.white,
              textStyle: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      );
    },
  ).whenComplete(controller.dispose);
}
