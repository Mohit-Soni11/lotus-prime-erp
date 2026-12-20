part of '../customer_metal_purchase_invoice_preview_screen.dart';

class _PurchaseDisplayProfileDrawer extends StatefulWidget {
  final PurchaseBillingModel model;
  final Color accentColor;
  final Future<PurchaseBillingModel> Function(
    String metal,
    PurchaseBillingFieldKey key,
    bool value,
  ) onFieldChanged;
  final Future<PurchaseBillingModel> Function(
    String metal,
    _PurchasePolicyPrintKey key,
    bool value,
  ) onPolicyPrintChanged;
  final Future<PurchaseBillingModel> Function(String metal) onReload;
  final Future<void> Function(String metal) onSave;
  final VoidCallback onClose;

  const _PurchaseDisplayProfileDrawer({
    required this.model,
    required this.accentColor,
    required this.onFieldChanged,
    required this.onPolicyPrintChanged,
    required this.onReload,
    required this.onSave,
    required this.onClose,
  });

  @override
  State<_PurchaseDisplayProfileDrawer> createState() =>
      _PurchaseDisplayProfileDrawerState();
}

class _PurchaseDisplayProfileDrawerState
    extends State<_PurchaseDisplayProfileDrawer> {
  late PurchaseBillingModel _model = widget.model;
  final Set<PurchaseBillingFieldKey> _updatingFields = {};
  final Set<_PurchasePolicyPrintKey> _updatingPolicyFields = {};
  final Map<PurchaseBillingFieldKey, int> _fieldUpdateSerials = {};
  final Map<_PurchasePolicyPrintKey, int> _policyUpdateSerials = {};
  bool _isReloading = false;
  bool _isSaving = false;

  @override
  void didUpdateWidget(covariant _PurchaseDisplayProfileDrawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.model != widget.model && _updatingFields.isEmpty) {
      _model = widget.model;
    }
  }

  Future<void> _setField(PurchaseBillingFieldKey key, bool value) async {
    final previous = _model;
    final requestSerial = (_fieldUpdateSerials[key] ?? 0) + 1;
    _fieldUpdateSerials[key] = requestSerial;
    final optimistic =
        PurchaseBillingMetalProfiles.setValue(previous, key, value);
    setState(() {
      _model = optimistic;
      _updatingFields.add(key);
    });

    try {
      final saved = await widget.onFieldChanged(_model.metal, key, value);
      if (!mounted || _fieldUpdateSerials[key] != requestSerial) return;
      setState(() => _model = saved);
    } catch (_) {
      if (!mounted || _fieldUpdateSerials[key] != requestSerial) return;
      setState(() => _model = previous);
    } finally {
      if (mounted && _fieldUpdateSerials[key] == requestSerial) {
        setState(() => _updatingFields.remove(key));
      }
    }
  }

  Future<void> _setPolicyPrintField(
    _PurchasePolicyPrintKey key,
    bool value,
  ) async {
    final previous = _model;
    final requestSerial = (_policyUpdateSerials[key] ?? 0) + 1;
    _policyUpdateSerials[key] = requestSerial;
    final optimistic = _setPurchasePolicyPrintValue(previous, key, value);
    setState(() {
      _model = optimistic;
      _updatingPolicyFields.add(key);
    });

    try {
      final saved = await widget.onPolicyPrintChanged(_model.metal, key, value);
      if (!mounted || _policyUpdateSerials[key] != requestSerial) return;
      setState(() => _model = saved);
    } catch (_) {
      if (!mounted || _policyUpdateSerials[key] != requestSerial) return;
      setState(() => _model = previous);
    } finally {
      if (mounted && _policyUpdateSerials[key] == requestSerial) {
        setState(() => _updatingPolicyFields.remove(key));
      }
    }
  }

  Future<void> _reload() async {
    setState(() => _isReloading = true);
    final restored = await widget.onReload(_model.metal);
    if (!mounted) return;
    setState(() {
      _model = restored;
      _isReloading = false;
      _updatingFields.clear();
      _updatingPolicyFields.clear();
    });
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    await widget.onSave(_model.metal);
    if (!mounted) return;
    setState(() => _isSaving = false);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final panelWidth = width < 560 ? width - 24 : 430.0;
    final fields = PurchaseBillingMetalProfiles.fieldsFor(_model.metal);

    return Container(
      width: panelWidth,
      height: double.infinity,
      margin: const EdgeInsets.fromLTRB(0, 16, 16, 16),
      decoration: BoxDecoration(
        color: PurchaseEntryColors.shellPanel,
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
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 12, 14),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: widget.accentColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.tune_rounded,
                      color: widget.accentColor,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_PurchaseDisplayProfileCard._metalLabel(_model.metal)} DISPLAY',
                          style: const TextStyle(
                            color: PurchaseEntryColors.shellTitle,
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 2),
                        const Text(
                          'Purchase Billing Setup controls',
                          style: TextStyle(
                            color: PurchaseEntryColors.shellMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: widget.onClose,
                    icon: const Icon(
                      Icons.close_rounded,
                      color: PurchaseEntryColors.shellMuted,
                    ),
                  ),
                ],
              ),
            ),
            const Divider(color: PurchaseEntryColors.shellBorder, height: 1),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  const _PurchaseDisplayDrawerSectionTitle(
                    title: 'ITEM DISPLAY',
                    subtitle:
                        'Metal-wise item and seller fields from Purchase Billing Setup',
                  ),
                  const SizedBox(height: 10),
                  for (final field in fields) ...[
                    _PurchaseDisplayToggleTile(
                      field: field,
                      value: PurchaseBillingMetalProfiles.valueFor(
                        _model,
                        field.key,
                      ),
                      accentColor: widget.accentColor,
                      isUpdating: _updatingFields.contains(field.key),
                      onChanged: (value) => _setField(field.key, value),
                    ),
                    const SizedBox(height: 10),
                  ],
                  const SizedBox(height: 6),
                  const _PurchaseDisplayDrawerSectionTitle(
                    title: 'POLICY & FOOTER',
                    subtitle:
                        'Control declaration, terms, policies and footer printed on PDF',
                  ),
                  const SizedBox(height: 10),
                  for (final policy in _purchasePolicyPrintDefinitions) ...[
                    _PurchasePolicyPrintToggleTile(
                      definition: policy,
                      value: _purchasePolicyPrintValue(_model, policy.key),
                      accentColor: widget.accentColor,
                      isUpdating: _updatingPolicyFields.contains(policy.key),
                      onChanged: (value) =>
                          _setPolicyPrintField(policy.key, value),
                    ),
                    const SizedBox(height: 10),
                  ],
                ],
              ),
            ),
            _PurchaseDisplayDrawerFooter(
              accentColor: widget.accentColor,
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
}

class _PurchaseDisplayDrawerFooter extends StatelessWidget {
  final Color accentColor;
  final bool isSaving;
  final bool isReloading;
  final VoidCallback onReload;
  final VoidCallback onSave;

  const _PurchaseDisplayDrawerFooter({
    required this.accentColor,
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
        color: PurchaseEntryColors.shellBg,
        border: Border(top: BorderSide(color: PurchaseEntryColors.shellBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: isSaving || isReloading ? null : onReload,
              icon: isReloading
                  ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        color: accentColor,
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.settings_backup_restore_rounded, size: 17),
              label: Text(isReloading ? 'RELOADING...' : 'RELOAD SAVED'),
              style: OutlinedButton.styleFrom(
                foregroundColor: PurchaseEntryColors.shellMuted,
                side: const BorderSide(color: PurchaseEntryColors.shellBorder),
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                textStyle: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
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
              label: Text(isSaving ? 'SAVING...' : 'SAVE DISPLAY PROFILE'),
              style: ElevatedButton.styleFrom(
                backgroundColor: accentColor,
                foregroundColor: Colors.white,
                minimumSize: const Size.fromHeight(44),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                textStyle: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PurchaseDisplayDrawerSectionTitle extends StatelessWidget {
  final String title;
  final String subtitle;

  const _PurchaseDisplayDrawerSectionTitle({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: PurchaseEntryColors.shellTitle,
            fontSize: 11,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.4,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: const TextStyle(
            color: PurchaseEntryColors.shellMuted,
            fontSize: 10.5,
            height: 1.25,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
