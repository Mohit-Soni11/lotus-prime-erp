part of '../pos_customer_details_panel.dart';

extension _CustomerOverlay on _PosCustomerDetailsPanelState {
  void _showSuggestionOverlay() {
    if (!mounted) return;
    _removeSuggestionOverlay();

    // Use the layer link belonging to the active field.
    final activeLink =
        _isMobileActive ? _mobileSuggestionLink : _nameSuggestionLink;

    final overlay = Overlay.of(context);
    _suggestionOverlay = OverlayEntry(
      builder: (ctx) => Positioned(
        width: 320,
        child: CompositedTransformFollower(
          link: activeLink,
          showWhenUnlinked: false,
          offset: const Offset(0, 52),
          child: Material(
            color: Colors.transparent,
            child: _CustomerSuggestionDropdown(
              ctrl: widget.ctrl,
              onQuickAdd: _quickAddCustomer,
              onSelected: () => _removeSuggestionOverlay(),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_suggestionOverlay!);
  }

  bool get _hasLookupText =>
      widget.ctrl.nameCtrl.text.trim().length >= 2 ||
      widget.ctrl.mobileCtrl.text.trim().length >= 3;

  bool get _noCustomerFound =>
      _hasLookupText &&
      widget.ctrl.canQuickAddCustomer &&
      widget.ctrl.selectedCustomer == null;

  Future<void> _quickAddCustomer() async {
    final ok = await widget.ctrl.quickCreateCustomer();
    if (!mounted) return;
    if (ok) {
      _removeSuggestionOverlay();
      AppFeedback.show(
        context,
        type: AppFeedbackType.success,
        message: 'Customer added for this sale.',
      );
      return;
    }

    AppFeedback.show(
      context,
      type: AppFeedbackType.error,
      message: 'Enter customer name or a valid 10-digit mobile number.',
    );
  }

  Future<void> _openCreateCustomerFlow() async {
    _removeSuggestionOverlay();
    FocusScope.of(context).unfocus();

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddCustomerScreen(
          onBack: () => Navigator.pop(context),
          onSaved: () => Navigator.pop(context),
        ),
      ),
    );

    if (!mounted) {
      return;
    }

    final query = widget.ctrl.nameCtrl.text.trim().isNotEmpty
        ? widget.ctrl.nameCtrl.text
        : widget.ctrl.mobileCtrl.text;
    if (query.trim().isNotEmpty) {
      await widget.ctrl.searchCustomersByName(query);
    }
  }
}
