part of '../new_girvi_screen.dart';

enum _SavedTicketAction { newTicket, openAccount, stay }

extension NewGirviActions on _NewGirviScreenState {
  // â”€â”€ ACTIONS â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€

  Future<void> _onSave({bool generateInvoice = false}) async {
    FocusScope.of(context).unfocus();
    if (!_validateGirviEntry()) return;
    if (!_validateDisbursementBankSelection()) return;

    if (generateInvoice) {
      await _openGirviInvoiceHub();
      return;
    }

    final ok = await _saveCurrentGirvi(invoiceGenerated: false);
    if (!ok || !mounted) return;

    await _handleSavedTicket(invoiceGenerated: false);
  }

  bool _validateGirviEntry() {
    _syncPledgedItemsToController();
    if (_pledgedItems.isEmpty) {
      _showError('Please add at least one pledged item before saving.');
      return false;
    }
    if (!(_formKey.currentState?.validate() ?? false)) {
      _showError('Please fix the errors above before saving.');
      return false;
    }
    if (!_ctrl.hasCustomer) {
      _showError('Please select a customer first.');
      return false;
    }
    if (_ctrl.loanAmount > 0) {
      final totalDisbursed = _totalDisbursementAmount;
      if (totalDisbursed <= 0) {
        _showError(
            'Enter the disbursement amount for Cash, UPI or Bank Transfer.');
        return false;
      }
      if ((totalDisbursed - _ctrl.loanAmount).abs() > 0.50) {
        final remaining = _ctrl.loanAmount - totalDisbursed;
        _showError(
          'Disbursement total must match the loan amount. Remaining ${_formatSmartMoney(remaining)}.',
        );
        return false;
      }
    }
    _syncPrimaryDisbursementMode();
    return true;
  }

  Future<bool> _saveCurrentGirvi({required bool invoiceGenerated}) {
    return _ctrl.saveLoan(
      items: _buildPersistenceItems(),
      disbursements: _buildPersistenceDisbursements(),
      invoiceGenerated: invoiceGenerated,
      idProofNumber: _ctrl.idProofType == null ? null : _idProofNoCtrl.text,
      idProofImagePath: _ctrl.idProofType == null ? null : _idProofImagePath,
      notes: _notesCtrl.text,
    );
  }

  bool _validateDisbursementBankSelection() {
    if (!_needsDisbursementBank) return true;
    if (_bankAccountsLoading || !_bankAccountsLoaded) {
      _showError('Wait for the bank accounts to load.');
      return false;
    }
    if (_bankAccountsError != null) {
      _showError('Refresh bank accounts before continuing.');
      return false;
    }
    for (final mode in const [
      GirviPaymentMode.upi,
      GirviPaymentMode.bankTransfer,
    ]) {
      if (_disbursementAmountFor(mode) <= 0) continue;
      final selectedId = _selectedDisbursementBankIds[mode];
      if (!_activeDisbursementBanks
          .any((account) => account.id == selectedId)) {
        _showError(
            'Choose an active bank account for ${_disbursementModeLabel(mode)}.');
        return false;
      }
    }
    return true;
  }

  List<GirviLoanItemInput> _buildPersistenceItems() {
    return _pledgedItems
        .map(
          (item) => GirviLoanItemInput(
            serialNo: item.serialNo,
            itemName: item.descriptionCtrl.text.trim(),
            metalType: item.metalType.dbValue,
            purity: item.purityLabel,
            purityFactor: item.entryPurityFactor,
            pieces: item.itemCount,
            huidNumber: item.huidCtrl.text.trim(),
            grossWeight: item.grossWeight,
            lessWeight: item.lessWeight,
            netWeight: item.netWeight,
            photoPaths: List.unmodifiable(item.validPhotoPaths),
          ),
        )
        .toList(growable: false);
  }

  List<GirviDisbursementInput> _buildPersistenceDisbursements() {
    final entries = <GirviDisbursementInput>[];
    for (final mode in _visibleDisbursementModes) {
      final amount = _disbursementAmountFor(mode);
      if (amount <= 0) continue;
      entries.add(
        GirviDisbursementInput(
          sequenceNo: entries.length + 1,
          mode: mode.dbValue,
          displayLabel: _disbursementModeLabel(mode),
          amount: amount,
          bankAccountId: _selectedDisbursementBankIds[mode],
        ),
      );
    }
    return List.unmodifiable(entries);
  }

  GirviInvoiceDraft _buildGirviInvoiceDraft() {
    final customer = _ctrl.selectedCustomer!;
    final payments = <GirviInvoicePayment>[];
    for (final mode in _visibleDisbursementModes) {
      final amount = _disbursementAmountFor(mode);
      if (amount > 0) {
        payments.add(
          GirviInvoicePayment(
            label: _disbursementModeLabel(mode),
            amount: amount,
          ),
        );
      }
    }

    return GirviInvoiceDraft(
      ticketNo: _ctrl.ticketNo,
      createdAt: DateTime.now(),
      customerName: customer.name,
      customerMobile: customer.mobile,
      customerCity: customer.city ?? '',
      customerAddress: _formatInvoiceCustomerAddress(customer),
      items: _pledgedItems.map((item) {
        final description = item.descriptionCtrl.text.trim();
        return GirviInvoiceItemDraft(
          serialNo: item.serialNo,
          metal: item.metalType.displayName,
          description: description.isEmpty
              ? 'Pledged item ${item.serialNo}'
              : description,
          purity: item.purityLabel,
          pieces: item.itemCount,
          grossWeight: item.grossWeight,
          lessWeight: item.lessWeight,
          netWeight: item.netWeight,
          huid: item.huidCtrl.text.trim(),
          photoPaths: List.unmodifiable(item.validPhotoPaths),
        );
      }).toList(growable: false),
      loanAmount: _ctrl.loanAmount,
      interestRate: _ctrl.interestRate,
      durationMonths: _ctrl.durationMonths,
      startDate: _ctrl.startDate,
      maturityDate: _ctrl.maturityDate,
      payments: List.unmodifiable(payments),
      disbursementSummary: _disbursementSummaryLabel,
      idProofType: _ctrl.idProofType?.displayName,
      idProofNumber: _idProofNoCtrl.text.trim(),
      idProofImagePath: _idProofImagePath,
      notes: _notesCtrl.text.trim(),
    );
  }

  String _formatInvoiceCustomerAddress(Customer customer) {
    return InvoiceAddressFormatter.fromParts(
      street: customer.addressLine1 ?? '',
      addressLine2: customer.addressLine2 ?? '',
      city: customer.city ?? '',
      state: customer.state ?? '',
      pincode: customer.pincode ?? '',
    );
  }

  Future<void> _resetAll() async {
    _formKey.currentState?.reset();
    for (final c in [
      _itemDescCtrl,
      _huidCtrl,
      _grossWtCtrl,
      _stoneWtCtrl,
      _loanAmtCtrl,
      _cashDisbursementCtrl,
      _upiDisbursementCtrl,
      _bankDisbursementCtrl,
      _idProofNoCtrl,
      _notesCtrl,
    ]) {
      c.clear();
    }
    _itemPhotoPath = null;
    _idProofImagePath = null;
    _selectedDisbursementBankIds.clear();
    await _ctrl.resetForm();
    _interestCtrl.clear();
    _durationCtrl.clear();
    _resetPledgedItems();
  }

  void _showError(String msg) {
    AppFeedback.show(
      context,
      type: AppFeedbackType.error,
      message: msg,
      duration: const Duration(seconds: 3),
    );
  }

  Future<void> _pickStartDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _ctrl.startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: GirviColors.brandGold,
            onPrimary: GirviColors.shellBg,
            surface: GirviColors.cardBg,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) _ctrl.setStartDate(picked);
  }

  void _openCustomerSearch() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SelectCustomerDialog.withLookups(
        lookups: _services.lookups,
        onSelected: (customer) {
          _ctrl.selectCustomer(customer);
          Navigator.pop(context);
        },
      ),
    );
  }

  Future<void> _pickKycPhotoFromGallery() async {
    if (_ctrl.idProofType == null) {
      _showError('Select a KYC document before attaching its photo.');
      return;
    }

    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      dialogTitle: 'Select KYC Document Photo',
    );
    final path = result?.files.single.path;
    if (path == null || path.isEmpty || !mounted) return;
    await _saveKycPhoto(path);
  }

  Future<void> _captureKycPhoto() async {
    if (_ctrl.idProofType == null) {
      _showError('Select a KYC document before taking its photo.');
      return;
    }

    final path = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const LiveCameraDialog(
        title: 'Capture KYC Document',
        guidance: 'Keep the full card visible and text readable.',
      ),
    );
    if (path == null || path.isEmpty || !mounted) return;
    await _saveKycPhoto(path);
  }

  Future<void> _saveKycPhoto(String sourcePath) async {
    try {
      final source = File(sourcePath);
      if (!source.existsSync()) {
        _showError('Selected KYC photo could not be found.');
        return;
      }

      final appDir = await AppStoragePaths.documentsDirectory();
      final photoDir =
          Directory(p.join(appDir.path, 'lotus_erp', 'girvi_kyc_photos'));
      if (!photoDir.existsSync()) {
        photoDir.createSync(recursive: true);
      }

      final safeTicket = _ctrl.ticketNo
          .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')
          .replaceAll(RegExp(r'_+'), '_');
      final extension =
          p.extension(sourcePath).isEmpty ? '.jpg' : p.extension(sourcePath);
      final savedPath = p.join(
        photoDir.path,
        '${safeTicket}_kyc_${DateTime.now().millisecondsSinceEpoch}$extension',
      );
      await source.copy(savedPath);

      if (!mounted) return;
      _setIdProofImagePath(savedPath);
    } catch (e) {
      AppLogger.debug('NewGirviScreen._saveKycPhoto error: $e');
      if (mounted) {
        _showError('KYC photo could not be attached. Please try again.');
      }
    }
  }

  void _removeKycPhoto() {
    _setIdProofImagePath(null);
  }

  void _showKycPhotoPreview() {
    final path = _idProofImagePath;
    if (path == null || path.isEmpty || !File(path).existsSync()) return;

    showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(28),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 760, maxHeight: 640),
          decoration: BoxDecoration(
            color: GirviColors.cardBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: GirviColors.cardBorder),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 10, 10),
                child: Row(
                  children: [
                    const Icon(
                      Icons.badge_outlined,
                      color: GirviColors.brandGold,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${_ctrl.idProofType?.displayName ?? 'KYC'} photo',
                        style: GoogleFonts.manrope(
                          color: GirviColors.textDark,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: GirviColors.divider),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(File(path), fit: BoxFit.contain),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
