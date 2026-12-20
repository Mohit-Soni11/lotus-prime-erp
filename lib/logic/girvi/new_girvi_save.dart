part of 'new_girvi_controller.dart';

extension _NewGirviSave on NewGirviController {
  Future<bool> _runSaveLoan({
    required List<GirviLoanItemInput> items,
    required List<GirviDisbursementInput> disbursements,
    required bool invoiceGenerated,
    required String? idProofNumber,
    required String? idProofImagePath,
    required String? notes,
  }) async {
    if (!hasCustomer) {
      _errorMessage = 'Please select a customer first';
      _publishChange();
      return false;
    }
    if (netWeight <= 0) {
      _errorMessage = 'Net weight must be greater than zero';
      _publishChange();
      return false;
    }
    if (_loanAmount <= 0) {
      _errorMessage = 'Loan amount must be greater than zero';
      _publishChange();
      return false;
    }
    if (_interestRate < 0 || _durationMonths <= 0) {
      _errorMessage = 'Please enter valid loan interest and duration.';
      _publishChange();
      return false;
    }
    if (_ticketNo.trim().isEmpty || _ticketNo.contains('---')) {
      _errorMessage = 'Ticket number is not ready. Please reopen this screen.';
      _publishChange();
      return false;
    }
    if (items.isEmpty) {
      _errorMessage = 'Please add at least one pledged item';
      _publishChange();
      return false;
    }

    _isSaving = true;
    _errorMessage = null;
    _lastSavedLoanId = _isEditMode ? _editingLoanId : null;
    _publishChange();

    try {
      final totalPieces = items.fold<int>(0, (sum, item) => sum + item.pieces);
      final totalGross =
          items.fold<double>(0.0, (sum, item) => sum + item.grossWeight);
      final totalLess =
          items.fold<double>(0.0, (sum, item) => sum + item.lessWeight);
      final totalNet =
          items.fold<double>(0.0, (sum, item) => sum + item.netWeight);
      final metalTypes = items.map((item) => item.metalType).toSet();
      final purities = items.map((item) => item.purity).toSet();
      final combinedDescription = items.map((item) {
        final pieceLabel =
            item.pieces == 1 ? '1 piece' : '${item.pieces} pieces';
        return 'Serial Number ${item.serialNo} - ${item.itemName.trim()} | '
            '${item.metalType} | ${item.purity} | $pieceLabel | '
            'Net Weight ${NewGirviController._formatStoredNumber(item.netWeight)} g';
      }).join('\n');
      final combinedHuid = items
          .map((item) => item.huidNumber?.trim() ?? '')
          .where((value) => value.isNotEmpty)
          .join(', ');
      final firstPhotoPath = items
          .expand((item) => item.photoPaths)
          .cast<String?>()
          .firstWhere((path) => path?.trim().isNotEmpty == true,
              orElse: () => null);
      final disbursementSummary = disbursements
          .map(
            (entry) =>
                '${entry.displayLabel} Rs ${NewGirviController._formatStoredNumber(entry.amount)}',
          )
          .join(' + ');

      final companion = GirviLoansCompanion.insert(
        ticketNo: _ticketNo,
        customerId: _selectedCustomer!.id,
        itemDescription: combinedDescription,
        itemCount: drift.Value(totalPieces),
        huidNumber:
            drift.Value(combinedHuid.isEmpty ? null : combinedHuid.trim()),
        itemPhotoPath: drift.Value(firstPhotoPath?.trim().isEmpty == true
            ? null
            : firstPhotoPath?.trim()),
        metalType: drift.Value(
          metalTypes.length == 1 ? metalTypes.single : MetalType.mixed.dbValue,
        ),
        metalPurity: drift.Value(
          purities.length == 1 ? purities.single : 'Mixed',
        ),
        grossWeight: drift.Value(totalGross),
        stoneWeight: drift.Value(totalLess),
        netWeight: drift.Value(totalNet),
        loanAmount: drift.Value(_loanAmount),
        interestRate: drift.Value(_interestRate),
        durationMonths: drift.Value(_durationMonths),
        disbursementMode: drift.Value(disbursementSummary),
        invoiceGenerated: drift.Value(
          invoiceGenerated || (_editingDetails?.loan.invoiceGenerated ?? false),
        ),
        startDate: drift.Value(_startDate),
        maturityDate: drift.Value(maturityDate),
        idProofType: drift.Value(_idProofType?.dbValue),
        idProofNumber: drift.Value(idProofNumber?.trim().isEmpty == true
            ? null
            : idProofNumber?.trim()),
        idProofImagePath: drift.Value(
          idProofImagePath?.trim().isEmpty == true
              ? null
              : idProofImagePath?.trim(),
        ),
        notes:
            drift.Value(notes?.trim().isEmpty == true ? null : notes?.trim()),
      );

      if (_isEditMode && _editingLoanId != null) {
        final updated = await _detailsRepo.updateLoanWithDetails(
          loanId: _editingLoanId!,
          loan: companion,
          items: items,
          disbursements: disbursements,
          expectedLoanAmount: _loanAmount,
        );
        if (!updated) {
          throw StateError('No Girvi ticket was updated.');
        }
        _editingDetails = await _detailsRepo.getLoanDetails(_editingLoanId!);
        _lastSavedLoanId = _editingLoanId;
        _successMessage = 'Girvi ticket $_ticketNo updated successfully!';
      } else {
        final loanId = await _detailsRepo.createLoanWithDetails(
          loan: companion,
          items: items,
          disbursements: disbursements,
          expectedLoanAmount: _loanAmount,
        );
        _lastSavedLoanId = loanId;
        _successMessage = 'Girvi ticket $_ticketNo created successfully!';
      }

      _isSaving = false;
      _publishChange();
      return true;
    } catch (e) {
      AppLogger.debug('NewGirviController.saveLoan error: $e');
      _errorMessage = 'Failed to save girvi. Please try again.';
      _isSaving = false;
      _publishChange();
      return false;
    }
  }
}
