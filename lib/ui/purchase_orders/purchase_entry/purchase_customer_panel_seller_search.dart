part of 'purchase_customer_panel.dart';

extension _PurchaseCustomerPanelSellerSearch on _PurchaseCustomerPanelState {
  void _onControllerChanged() {
    if (!mounted) {
      return;
    }

    _updateView(() {});

    if (widget.ctrl.customerSuggestions.isEmpty) {
      _removeSuggestionOverlay();
      return;
    }

    _showSuggestionOverlay();
  }

  void _removeSuggestionOverlay() {
    _suggestionOverlay?.remove();
    _suggestionOverlay = null;
  }

  void _showSuggestionOverlay() {
    if (!mounted) {
      return;
    }
    _removeSuggestionOverlay();

    final activeLink =
        _isMobileActive ? _mobileSuggestionLink : _nameSuggestionLink;

    _suggestionOverlay = OverlayEntry(
      builder: (context) {
        final screenWidth = MediaQuery.sizeOf(context).width;
        final overlayWidth = screenWidth > 392
            ? 360.0
            : (screenWidth - 32.0).clamp(220.0, 360.0).toDouble();

        return Positioned(
          width: overlayWidth,
          child: CompositedTransformFollower(
            link: activeLink,
            showWhenUnlinked: false,
            offset: const Offset(0, 54),
            child: Material(
              color: Colors.transparent,
              child: _PurchaseLookupDropdown(
                ctrl: widget.ctrl,
                onSelectCustomer: (customer) async {
                  FocusScope.of(context).unfocus();
                  await widget.ctrl.selectCustomer(customer);
                  _removeSuggestionOverlay();
                },
              ),
            ),
          ),
        );
      },
    );
    Overlay.of(context).insert(_suggestionOverlay!);
  }

  Future<void> _openCreateFlow() async {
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
    if (query.isNotEmpty) {
      await widget.ctrl.searchCustomers(query);
    }
  }

  Future<void> _quickCreateSeller() async {
    _removeSuggestionOverlay();
    FocusScope.of(context).unfocus();

    final ok = await widget.ctrl.quickCreateSeller();
    if (!mounted) {
      return;
    }
    AppFeedback.show(
      context,
      type: ok ? AppFeedbackType.success : AppFeedbackType.error,
      message: ok
          ? 'Seller added for this purchase.'
          : 'Enter seller name or a valid 10-digit mobile number.',
    );
  }
}
