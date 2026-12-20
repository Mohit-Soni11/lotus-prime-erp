part of '../customer_metal_purchase_invoice_preview_screen.dart';

class _PurchaseShopPrintProfileDrawer extends StatefulWidget {
  final ShopPrintInformationState? Function() stateProvider;
  final Future<void> Function(ShopPrintField field, bool enabled)
      onFieldChanged;
  final ValueChanged<ShopPrintField> onMissingFieldTap;
  final Future<void> Function() onReload;
  final Future<void> Function() onSave;
  final VoidCallback onClose;

  const _PurchaseShopPrintProfileDrawer({
    required this.stateProvider,
    required this.onFieldChanged,
    required this.onMissingFieldTap,
    required this.onReload,
    required this.onSave,
    required this.onClose,
  });

  @override
  State<_PurchaseShopPrintProfileDrawer> createState() =>
      _PurchaseShopPrintProfileDrawerState();
}

class _PurchaseShopPrintProfileDrawerState
    extends State<_PurchaseShopPrintProfileDrawer> {
  bool _isSaving = false;
  bool _isReloading = false;
  ShopPrintInformationState? _localState;

  @override
  void initState() {
    super.initState();
    _localState = widget.stateProvider();
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    await widget.onSave();
    if (!mounted) return;
    setState(() => _isSaving = false);
    widget.onClose();
  }

  Future<void> _reload() async {
    setState(() => _isReloading = true);
    await widget.onReload();
    if (!mounted) return;
    setState(() {
      _localState = widget.stateProvider();
      _isReloading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final panelWidth = width < 760 ? width - 24 : 720.0;

    return Container(
      width: panelWidth,
      height: double.infinity,
      margin: const EdgeInsets.fromLTRB(0, 16, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PurchaseEntryColors.shellBorder),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 28,
            offset: Offset(-10, 0),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          children: [
            _PurchaseShopPrintDrawerHeader(onClose: widget.onClose),
            Expanded(child: _body()),
            _PurchaseShopPrintDrawerFooter(
              isSaving: _isSaving,
              isReloading: _isReloading,
              onReload: _reload,
              onSave: _save,
            ),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    final state = _localState ?? widget.stateProvider();
    if (state == null) {
      return const Center(
        child: CircularProgressIndicator(
          color: PurchaseEntryColors.success,
        ),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _PurchaseShopPrintSummaryStrip(state: state),
        const SizedBox(height: 14),
        for (final group in ShopPrintFieldGroup.values) ...[
          ShopPrintInformationSection(
            group: group,
            fields: state.fields
                .where((field) => field.group == group)
                .toList(growable: false),
            isEnabled: state.isEnabled,
            onChanged: (field, enabled) async {
              final current = _localState ?? widget.stateProvider();
              if (current != null) {
                final enabledIds = {...current.enabledFieldIds};
                if (enabled) {
                  enabledIds.add(field.id);
                } else {
                  enabledIds.remove(field.id);
                }
                setState(() {
                  _localState = current.copyWith(enabledFieldIds: enabledIds);
                });
              }
              await widget.onFieldChanged(field, enabled);
              if (mounted) {
                setState(() => _localState = widget.stateProvider());
              }
            },
            onMissingFieldTap: widget.onMissingFieldTap,
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}

class _PurchaseShopPrintDrawerHeader extends StatelessWidget {
  final VoidCallback onClose;

  const _PurchaseShopPrintDrawerHeader({
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 12, 14),
      decoration: const BoxDecoration(
        color: PurchaseEntryColors.shellPanel,
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
        border:
            Border(bottom: BorderSide(color: PurchaseEntryColors.shellBorder)),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: PurchaseEntryColors.success.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.storefront_rounded,
              color: PurchaseEntryColors.success,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'BUSINESS PRINT PROFILE',
                  style: TextStyle(
                    color: PurchaseEntryColors.shellTitle,
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Controls business information with live purchase invoice preview',
                  style: TextStyle(
                    color: PurchaseEntryColors.shellMuted,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onClose,
            icon: const Icon(
              Icons.close_rounded,
              color: PurchaseEntryColors.shellMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _PurchaseShopPrintSummaryStrip extends StatelessWidget {
  final ShopPrintInformationState state;

  const _PurchaseShopPrintSummaryStrip({required this.state});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _PurchaseDrawerMetric(
              icon: Icons.toggle_on_rounded,
              label: '${state.enabledCount} Enabled',
              color: PurchaseEntryColors.success,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _PurchaseDrawerMetric(
              icon: Icons.verified_rounded,
              label: '${state.configuredCount}/${state.fields.length} Ready',
              color: PurchaseEntryColors.purchaseAccent,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _PurchaseDrawerMetric(
              icon: state.missingCount == 0
                  ? Icons.check_circle_rounded
                  : Icons.info_outline_rounded,
              label: '${state.missingCount} Missing',
              color: state.missingCount == 0
                  ? PurchaseEntryColors.success
                  : PurchaseEntryColors.warning,
            ),
          ),
        ],
      ),
    );
  }
}

class _PurchaseDrawerMetric extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _PurchaseDrawerMetric({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.20)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PurchaseShopPrintDrawerFooter extends StatelessWidget {
  final bool isSaving;
  final bool isReloading;
  final VoidCallback onReload;
  final VoidCallback onSave;

  const _PurchaseShopPrintDrawerFooter({
    required this.isSaving,
    required this.isReloading,
    required this.onReload,
    required this.onSave,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: const BoxDecoration(
        color: Color(0xFFF8FAFC),
        border: Border(top: BorderSide(color: Color(0xFFE5E7EB))),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: isSaving || isReloading ? null : onReload,
              icon: isReloading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded, size: 17),
              label: Text(isReloading ? 'RELOADING...' : 'RELOAD SAVED'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: ElevatedButton.icon(
              onPressed: isSaving || isReloading ? null : onSave,
              icon: isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.save_rounded, size: 17),
              label: Text(isSaving ? 'SAVING...' : 'SAVE BUSINESS PROFILE'),
              style: ElevatedButton.styleFrom(
                backgroundColor: PurchaseEntryColors.success,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
