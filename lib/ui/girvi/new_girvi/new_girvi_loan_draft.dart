part of 'new_girvi_screen.dart';

extension _NewGirviLoanDraft on _NewGirviScreenState {
  void _applyLoadedGirviToForm(GirviLoanDetails details) {
    final loan = details.loan;

    for (final item in _pledgedItems) {
      item.dispose();
    }
    _pledgedItems.clear();

    for (final itemDetails in details.items) {
      final draft = _createPledgedItemDraft(itemDetails.item.serialNo);
      _pledgedItems.add(draft);
      _populatePledgedDraft(draft, itemDetails);
    }

    _setControllerTextIfChanged(_idProofNoCtrl, loan.idProofNumber ?? '');
    _setControllerTextIfChanged(_notesCtrl, loan.notes ?? '');
    _setControllerTextIfChanged(
      _interestCtrl,
      loan.interestRate > 0 ? _formatSmartNumber(loan.interestRate) : '',
    );
    _setControllerTextIfChanged(
      _durationCtrl,
      loan.durationMonths > 0 ? loan.durationMonths.toString() : '',
    );
    _setControllerTextIfChanged(
      _loanAmtCtrl,
      loan.loanAmount > 0 ? _formatSmartNumber(loan.loanAmount) : '',
    );
    _idProofImagePath = loan.idProofImagePath;

    for (final controller in _disbursementControllers) {
      _setControllerTextIfChanged(controller, '');
    }
    for (final disbursement in details.disbursements) {
      final mode = GirviPaymentMode.fromDb(disbursement.mode);
      if (!_visibleDisbursementModes.contains(mode)) continue;
      _setControllerTextIfChanged(
        _disbursementControllerFor(mode),
        _formatSmartNumber(disbursement.amount),
      );
      if (disbursement.bankAccountId case final bankId?) {
        _selectedDisbursementBankIds[mode] = bankId;
      }
    }

    _syncPledgedItemsToController();
    _syncPrimaryDisbursementMode();
    _itemPhotoPath = _firstAttachedItemPhoto();
    if (mounted) _updateView(() {});
  }

  void _populatePledgedDraft(
    _PledgedItemDraft draft,
    GirviLoanItemDetails details,
  ) {
    final item = details.item;
    final metal = MetalType.fromDb(item.metalType);
    draft.metalType = metal;

    final matchedPurity = _matchPurityText(metal, item.purity);
    if (matchedPurity == null) {
      draft.purity = MetalPurity.other;
      _setControllerTextIfChanged(draft.customPurityCtrl, item.purity);
    } else {
      draft.purity = matchedPurity;
      _setControllerTextIfChanged(
          draft.customPurityCtrl, matchedPurity.shortLabel);
    }

    _setControllerTextIfChanged(draft.descriptionCtrl, item.itemName);
    _setControllerTextIfChanged(draft.piecesCtrl, item.pieces.toString());
    _setControllerTextIfChanged(draft.huidCtrl, item.huidNumber ?? '');
    _setControllerTextIfChanged(
      draft.grossCtrl,
      item.grossWeight > 0 ? _formatSmartNumber(item.grossWeight) : '',
    );
    _setControllerTextIfChanged(
      draft.lessCtrl,
      item.lessWeight > 0 ? _formatSmartNumber(item.lessWeight) : '',
    );
    draft.photoPaths
      ..clear()
      ..addAll(details.photos.map((photo) => photo.filePath));
  }

  _PledgedItemDraft _createPledgedItemDraft(int serialNo) {
    return _PledgedItemDraft(
      serialNo: serialNo,
      onChanged: _onPledgedItemChanged,
    );
  }

  void _onPledgedItemChanged() {
    _syncPledgedItemsToController();
    if (mounted) _updateView(() {});
  }

  void _addPledgedItem() {
    if (!mounted) return;
    late final _PledgedItemDraft item;
    _updateView(() {
      item = _createPledgedItemDraft(_pledgedItems.length + 1);
      _pledgedItems.add(item);
    });
    _syncPledgedItemsToController();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      item.descriptionFocus.requestFocus();
    });
  }

  void _removePledgedItem(_PledgedItemDraft item) {
    if (!mounted) return;
    _updateView(() {
      _pledgedItems.remove(item);
      for (var i = 0; i < _pledgedItems.length; i++) {
        _pledgedItems[i].serialNo = i + 1;
      }
    });
    item.dispose();
    _syncPledgedItemsToController();
  }

  void _addPledgedItemPhotoPaths(_PledgedItemDraft item, List<String> paths) {
    if (!mounted) return;
    _updateView(() => item.photoPaths.addAll(paths));
    _syncPledgedItemsToController();
  }

  void _removePledgedItemPhotoPath(_PledgedItemDraft item, String path) {
    if (!mounted) return;
    _updateView(() => item.photoPaths.remove(path));
    _syncPledgedItemsToController();
  }

  void _clearPledgedItemPhotos(_PledgedItemDraft item) {
    if (!mounted) return;
    _updateView(() => item.photoPaths.clear());
    _syncPledgedItemsToController();
  }

  void _resetPledgedItems() {
    for (final item in _pledgedItems) {
      item.dispose();
    }
    _pledgedItems.clear();
    _syncPledgedItemsToController();
    if (mounted) _updateView(() {});
  }

  void _syncPledgedItemsToController() {
    if (_pledgedItems.isEmpty) {
      _setControllerTextIfChanged(_grossWtCtrl, '');
      _setControllerTextIfChanged(_stoneWtCtrl, '');
      _setControllerTextIfChanged(_loanAmtCtrl, '');
      _setControllerTextIfChanged(_itemDescCtrl, '');
      _setControllerTextIfChanged(_huidCtrl, '');
      _itemPhotoPath = null;
      _ctrl.clearStructuredItems();
      return;
    }

    final totalGross =
        _pledgedItems.fold<double>(0, (sum, item) => sum + item.grossWeight);
    final totalLess =
        _pledgedItems.fold<double>(0, (sum, item) => sum + item.lessWeight);
    final totalPieces =
        _pledgedItems.fold<int>(0, (sum, item) => sum + item.itemCount);
    final first = _pledgedItems.first;

    _setControllerTextIfChanged(
      _grossWtCtrl,
      totalGross > 0 ? _formatSmartNumber(totalGross) : '',
    );
    _setControllerTextIfChanged(
      _stoneWtCtrl,
      totalLess > 0 ? _formatSmartNumber(totalLess) : '',
    );
    _setControllerTextIfChanged(_itemDescCtrl, _combinedItemDescription());
    _setControllerTextIfChanged(_huidCtrl, _combinedHuidNumbers());
    _itemPhotoPath = _firstAttachedItemPhoto();

    _ctrl.syncStructuredItems(
      itemCount: totalPieces,
      grossWeight: totalGross,
      stoneWeight: totalLess,
      metalType: first.metalType,
      metalPurity: first.purity,
    );
  }
}
