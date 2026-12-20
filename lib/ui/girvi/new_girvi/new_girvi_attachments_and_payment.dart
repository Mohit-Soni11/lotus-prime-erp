part of 'new_girvi_screen.dart';

extension _NewGirviAttachmentsAndPayment on _NewGirviScreenState {
  void _setControllerTextIfChanged(
    TextEditingController controller,
    String value,
  ) {
    if (controller.text == value) return;
    controller.text = value;
  }

  String _combinedItemDescription() {
    final lines = <String>[];
    for (final item in _pledgedItems) {
      final description = item.descriptionCtrl.text.trim();
      final title = description.isEmpty ? 'Pledged item' : description;
      final pieceLabel =
          item.itemCount == 1 ? '1 piece' : '${item.itemCount} pieces';
      lines.add(
        'Serial Number ${item.serialNo} - $title | '
        '${item.metalType.displayName} | ${item.purityLabel} | '
        '$pieceLabel | Net Weight ${_formatSmartWeight(item.netWeight)}',
      );
    }
    return lines.join('\n');
  }

  String _combinedHuidNumbers() {
    return _pledgedItems
        .map((item) => item.huidCtrl.text.trim())
        .where((value) => value.isNotEmpty)
        .join(', ');
  }

  String? _firstAttachedItemPhoto() {
    for (final item in _pledgedItems) {
      final paths = item.validPhotoPaths;
      if (paths.isNotEmpty) return paths.first;
    }
    return null;
  }

  void _onControllerUpdate() {
    if (_loanAmtFocus.hasFocus || _loanAmtCtrl.text.trim().isNotEmpty) return;
    final ctrlVal =
        _ctrl.loanAmount > 0 ? _formatSmartNumber(_ctrl.loanAmount) : '';
    if (_loanAmtCtrl.text != ctrlVal) {
      _loanAmtCtrl.text = ctrlVal;
    }
  }

  void _setItemPhotoPath(String? path) {
    if (!mounted) return;
    _updateView(() => _itemPhotoPath = path);
  }

  void _setIdProofImagePath(String? path) {
    if (!mounted) return;
    _updateView(() => _idProofImagePath = path);
  }

  void _onSummaryTextChanged() {
    if (mounted) _updateView(() {});
  }

  void _handleBackNavigation() {
    if (widget.onBack != null) {
      widget.onBack!();
      return;
    }
    Navigator.of(context).maybePop();
  }

  List<TextEditingController> get _disbursementControllers => [
        _cashDisbursementCtrl,
        _upiDisbursementCtrl,
        _bankDisbursementCtrl,
      ];

  TextEditingController _disbursementControllerFor(GirviPaymentMode mode) {
    switch (mode) {
      case GirviPaymentMode.cash:
        return _cashDisbursementCtrl;
      case GirviPaymentMode.upi:
        return _upiDisbursementCtrl;
      case GirviPaymentMode.bankTransfer:
      case GirviPaymentMode.neft:
        return _bankDisbursementCtrl;
      case GirviPaymentMode.cheque:
        throw UnsupportedError('Cheque is unavailable for new Girvi tickets.');
    }
  }

  double _parseAmount(TextEditingController controller) {
    return double.tryParse(controller.text.trim().replaceAll(',', '')) ?? 0.0;
  }

  double _disbursementAmountFor(GirviPaymentMode mode) =>
      _parseAmount(_disbursementControllerFor(mode));

  double get _totalDisbursementAmount =>
      _disbursementControllers.fold(0.0, (sum, c) => sum + _parseAmount(c));

  double get _remainingDisbursementAmount =>
      (_ctrl.loanAmount - _totalDisbursementAmount);

  String get _disbursementSummaryLabel {
    final parts = <String>[];
    for (final mode in _visibleDisbursementModes) {
      final amount = _disbursementAmountFor(mode);
      if (amount > 0) {
        parts.add(
            '${_disbursementModeLabel(mode)} ${_formatSmartMoney(amount)}');
      }
    }
    if (parts.isEmpty) return _ctrl.disbursementMode.displayName;
    return parts.join(' + ');
  }

  String _disbursementModeLabel(GirviPaymentMode mode) {
    switch (mode) {
      case GirviPaymentMode.cash:
        return 'Cash';
      case GirviPaymentMode.upi:
        return 'UPI';
      case GirviPaymentMode.bankTransfer:
        return 'Bank Transfer';
      case GirviPaymentMode.cheque:
        return 'Cheque';
      case GirviPaymentMode.neft:
        return 'Bank Transfer';
    }
  }

  IconData _disbursementModeIcon(GirviPaymentMode mode) {
    switch (mode) {
      case GirviPaymentMode.cash:
        return GirviIcons.cash;
      case GirviPaymentMode.upi:
        return GirviIcons.upi;
      case GirviPaymentMode.bankTransfer:
      case GirviPaymentMode.neft:
        return GirviIcons.bank;
      case GirviPaymentMode.cheque:
        return Icons.receipt_long_outlined;
    }
  }

  Color _disbursementModeColor(GirviPaymentMode mode) {
    switch (mode) {
      case GirviPaymentMode.cash:
        return GirviColors.success;
      case GirviPaymentMode.upi:
        return GirviColors.info;
      case GirviPaymentMode.bankTransfer:
      case GirviPaymentMode.neft:
        return GirviColors.purple;
      case GirviPaymentMode.cheque:
        return GirviColors.warning;
    }
  }

  List<GirviPaymentMode> get _visibleDisbursementModes => const [
        GirviPaymentMode.cash,
        GirviPaymentMode.upi,
        GirviPaymentMode.bankTransfer,
      ];

  void _onDisbursementAmountChanged() {
    _syncPrimaryDisbursementMode();
    if (_needsDisbursementBank &&
        !_bankAccountsLoaded &&
        !_bankAccountsLoading) {
      unawaited(_loadDisbursementBankAccounts());
    }
    if (mounted) _updateView(() {});
  }

  bool get _needsDisbursementBank =>
      _disbursementAmountFor(GirviPaymentMode.upi) > 0 ||
      _disbursementAmountFor(GirviPaymentMode.bankTransfer) > 0;

  Future<void> _loadDisbursementBankAccounts() async {
    if (_bankAccountsLoading) return;
    _updateView(() {
      _bankAccountsLoading = true;
      _bankAccountsError = null;
    });
    try {
      final accounts = await _services.lookups.activeBanks(sortByName: true);
      if (!mounted) return;
      final activeIds = accounts.map((account) => account.id).toSet();
      _updateView(() {
        _activeDisbursementBanks = accounts;
        _bankAccountsLoaded = true;
        _bankAccountsLoading = false;
        _selectedDisbursementBankIds.removeWhere(
          (_, bankId) => !activeIds.contains(bankId),
        );
      });
    } catch (_) {
      if (!mounted) return;
      _updateView(() {
        _bankAccountsLoading = false;
        _bankAccountsLoaded = true;
        _bankAccountsError = 'Bank accounts could not be loaded.';
      });
    }
  }

  void _selectDisbursementBank(GirviPaymentMode mode, int? bankId) {
    _updateView(() {
      if (bankId == null) {
        _selectedDisbursementBankIds.remove(mode);
      } else {
        _selectedDisbursementBankIds[mode] = bankId;
      }
    });
  }

  void _syncPrimaryDisbursementMode() {
    for (final mode in _visibleDisbursementModes) {
      if (_disbursementAmountFor(mode) > 0) {
        if (_ctrl.disbursementMode != mode) _ctrl.setDisbursementMode(mode);
        return;
      }
    }
  }

  void _activateDisbursementMode(GirviPaymentMode mode) {
    final controller = _disbursementControllerFor(mode);
    if (_parseAmount(controller) <= 0 && _ctrl.loanAmount > 0) {
      final remaining = _remainingDisbursementAmount;
      final fill = remaining > 0
          ? remaining
          : (_totalDisbursementAmount <= 0 ? _ctrl.loanAmount : 0.0);
      if (fill > 0) controller.text = _formatSmartNumber(fill);
    }
    _ctrl.setDisbursementMode(mode);
    if (mounted) _updateView(() {});
  }
}
