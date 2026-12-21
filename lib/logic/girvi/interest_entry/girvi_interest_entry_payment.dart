part of 'girvi_interest_entry_controller.dart';

extension _GirviInterestEntryPayment on GirviInterestEntryController {
  Future<bool> _runRecordPayment() async {
    if (_isSaving) return false;
    final selected = _selectedLoan;
    if (selected == null) {
      _errorMessage = 'Select a girvi ticket before recording a payment.';
      _publishChange();
      return false;
    }

    final collectionDate = _dateOnly(_paymentDate);
    if (collectionDate.isBefore(_dateOnly(selected.loan.startDate))) {
      _errorMessage = 'Collection date cannot be before the pledge date.';
      _publishChange();
      return false;
    }
    if (collectionDate.isAfter(_dateOnly(DateTime.now()))) {
      _errorMessage = 'Collection date cannot be in the future.';
      _publishChange();
      return false;
    }

    final value = isInterestEntry ? amount : releaseSettlementValue;
    if (!isReadyForDelivery && value <= 0) {
      _errorMessage = 'Enter a valid payment amount.';
      _publishChange();
      return false;
    }

    if (isInterestEntry &&
        (!value.isFinite ||
            (value * 100).round() >
                (netInterestDueForSelected * 100).round())) {
      _errorMessage =
          'Enter no more than the interest due of Rs ${netInterestDueForSelected.toStringAsFixed(2)}.';
      _publishChange();
      return false;
    }
    if (_paymentType == GirviPaymentType.fullRelease) {
      if (releaseDiscount < 0) {
        _errorMessage = 'Discount cannot be negative.';
        _publishChange();
        return false;
      }
      if (releaseDiscount > netInterestDueForSelected + 0.005) {
        _errorMessage = 'Interest discount cannot exceed interest due.';
        _publishChange();
        return false;
      }
      if (releasePrincipalReceived > releasePrincipalDueForSelected + 0.005) {
        _errorMessage = 'Principal received cannot exceed principal due.';
        _publishChange();
        return false;
      }
      if (releaseInterestReceived > netInterestDueForSelected + 0.005) {
        _errorMessage = 'Interest received cannot exceed interest due.';
        _publishChange();
        return false;
      }
      if (releaseSettlementValue > releaseTotalDueForSelected + 0.005) {
        _errorMessage =
            'Payment plus discount cannot exceed the total settlement due.';
        _publishChange();
        return false;
      }
      if (releaseDiscount > 0.01 &&
          releaseSettlementValue + 0.005 < releaseTotalDueForSelected) {
        _errorMessage =
            'Discount can only be approved when the complete Girvi settlement is cleared.';
        _publishChange();
        return false;
      }
      if (!isReadyForDelivery &&
          _dateOnly(_expectedDeliveryDate).isBefore(_dateOnly(_paymentDate))) {
        _errorMessage =
            'Expected pickup date cannot be before collection date.';
        _publishChange();
        return false;
      }
    }

    _isSaving = true;
    _errorMessage = null;
    _successMessage = null;
    _publishChange();

    try {
      if (_paymentType == GirviPaymentType.fullRelease) {
        if (isReadyForDelivery) {
          final deliveredAt = DateTime.now();
          await _repo.markGirviDelivered(
            loanId: selected.loan.id,
            deliveredAt: deliveredAt,
            deliveredBy: 'Staff',
          );
          _successMessage = 'Girvi item delivered successfully.';
        } else {
          final result = await _repo.recordReleaseSettlement(
            loanId: selected.loan.id,
            principalDue: releasePrincipalDueForSelected,
            interestDue: netInterestDueForSelected,
            principalReceived: releasePrincipalReceived,
            interestReceived: releaseInterestReceived,
            discountAmount: releaseDiscount,
            paymentMode: _paymentMode,
            bankAccountId: _bankAccountId,
            paymentDate: _paymentDate,
            expectedDeliveryDate: _expectedDeliveryDate,
            receiptNo: _paymentReferenceNo.isEmpty ? null : _paymentReferenceNo,
            notes: _notes.trim().isEmpty ? null : _notes.trim(),
            processedBy: 'Staff',
          );
          _successMessage = result.fullySettled
              ? result.discountApplied > 0
                  ? 'Settlement complete with discount. Girvi is ready for delivery.'
                  : 'Settlement complete. Girvi is ready for delivery.'
              : 'Partial settlement recorded. Balance remains pending.';
        }
      } else {
        await _repo.recordInterestLedgerPayment(
          loanId: selected.loan.id,
          paymentMode: _paymentMode,
          bankAccountId: _bankAccountId,
          amount: value,
          paymentDate: _paymentDate,
          receiptNo: _paymentReferenceNo.isEmpty ? null : _paymentReferenceNo,
          notes: _notes.trim().isEmpty ? null : _notes.trim(),
        );
      }

      _successMessage ??= 'Interest payment recorded successfully.';
      await _reloadAfterMutation(selectedId: selected.loan.id);
      return true;
    } on ArgumentError catch (error) {
      AppLogger.debug(
        'GirviInterestEntryController.recordPayment validation error: $error',
      );
      _errorMessage = _readableError(error.message) ??
          'Payment entry could not be recorded with the entered values.';
      return false;
    } on StateError catch (error) {
      AppLogger.debug(
        'GirviInterestEntryController.recordPayment state error: $error',
      );
      _errorMessage = _readableError(error.message) ??
          'Selected Girvi ticket is not ready for this action.';
      return false;
    } catch (error) {
      AppLogger.debug(
        'GirviInterestEntryController.recordPayment error: $error',
      );
      _errorMessage = 'Payment entry failed. Please review and try again.';
      return false;
    } finally {
      _isSaving = false;
      _publishChange();
    }
  }

  String? _readableError(Object? message) {
    final value = message?.toString().trim();
    return value == null || value.isEmpty ? null : value;
  }

  DateTime _dateOnly(DateTime value) {
    return DateTime(value.year, value.month, value.day);
  }
}
