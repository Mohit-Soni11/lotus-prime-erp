part of 'girvi_interest_entry_controller.dart';

extension _GirviInterestEntryLoanSelection on GirviInterestEntryController {
  Future<void> _loadLoans() async {
    final rows = await _repo.getLoansWithCustomer();
    _allLoans = rows.where((item) => !item.loan.isClosed).toList()
      ..sort((a, b) {
        final ticketOrder = GirviTicketNumberOrder.compareNewestFirst(
          a.loan.ticketNo,
          b.loan.ticketNo,
        );
        return ticketOrder != 0 ? ticketOrder : b.loan.id.compareTo(a.loan.id);
      });
    _customerAccounts = _buildCustomerAccounts(_allLoans);
  }

  void _applySearch() {
    if (_searchQuery.isEmpty) {
      _filteredLoans = List<GirviLoanWithCustomer>.from(_allLoans);
    } else {
      _filteredLoans = _allLoans.where((item) {
        final loan = item.loan;
        return loan.ticketNo.toLowerCase().contains(_searchQuery) ||
            item.customerName.toLowerCase().contains(_searchQuery) ||
            item.customerMobile.contains(_searchQuery) ||
            loan.itemDescription.toLowerCase().contains(_searchQuery);
      }).toList();
    }

    _filteredCustomerAccounts = _buildCustomerAccounts(_filteredLoans);
    _syncSelectionWithFilteredResults();
  }

  Future<void> _setSelectedLoan(
    GirviLoanWithCustomer data, {
    bool notifyAtStart = true,
  }) async {
    _selectedCustomerId = data.loan.customerId;
    _selectedLoan = data;
    _payments = [];
    _ledgerBalances = const {};
    _errorMessage = null;
    _successMessage = null;
    _resetFormFromLoan(data);

    if (notifyAtStart) _publishChange();

    final results = await Future.wait([
      _repo.getPaymentModelsForLoan(data.loan.id),
      _repo.generateNextPaymentReceiptNo(),
    ]);

    _payments = results[0] as List<GirviPaymentModel>;
    _ledgerBalances = GirviLedgerBalanceService.calculate(data, _payments);
    _paymentReferenceNo = results[1] as String;
    if (_paymentType == GirviPaymentType.interest) {
      _amountInput = '';
    } else if (_paymentType == GirviPaymentType.fullRelease) {
      _releasePrincipalInput =
          _formatAmountInput(releasePrincipalDueForSelected);
      _releaseInterestInput = _formatAmountInput(netInterestDueForSelected);
      _releaseDiscountInput = '';
      _expectedDeliveryDate = data.loan.expectedDeliveryDate ?? DateTime.now();
    }
    _publishChange();
  }

  Future<void> _reloadAfterMutation({
    int? selectedId,
    bool keepMessages = false,
  }) async {
    final success = _successMessage;
    final error = _errorMessage;
    final previousPaymentType = _paymentType;
    await _loadLoans();
    _applySearch();

    GirviLoanWithCustomer? next;
    if (selectedId != null) {
      for (final item in _allLoans) {
        if (item.loan.id == selectedId) {
          next = item;
          break;
        }
      }
    }

    if (next == null) {
      _clearSelectedLoan(clearCustomer: _selectedCustomerId == null);
    } else {
      await _setSelectedLoan(next, notifyAtStart: false);
      if (previousPaymentType == GirviPaymentType.fullRelease &&
          next.loan.girviStatus == GirviStatus.partialRelease) {
        _paymentType = GirviPaymentType.fullRelease;
        _releasePrincipalInput =
            _formatAmountInput(releasePrincipalDueForSelected);
        _releaseInterestInput = _formatAmountInput(netInterestDueForSelected);
        _releaseDiscountInput = '';
      }
    }

    if (keepMessages) {
      _successMessage = success;
      _errorMessage = error;
    } else if (success != null) {
      _successMessage = success;
    }
  }

  List<GirviCustomerGirviAccount> _buildCustomerAccounts(
    List<GirviLoanWithCustomer> loans,
  ) {
    final grouped = <int, List<GirviLoanWithCustomer>>{};
    for (final item in loans) {
      grouped.putIfAbsent(item.loan.customerId, () => []).add(item);
    }

    final accounts = grouped.entries.map((entry) {
      final customerLoans = entry.value
        ..sort((a, b) {
          final ticketOrder = GirviTicketNumberOrder.compareNewestFirst(
            a.loan.ticketNo,
            b.loan.ticketNo,
          );
          return ticketOrder != 0
              ? ticketOrder
              : b.loan.id.compareTo(a.loan.id);
        });
      return GirviCustomerGirviAccount(
        customerId: entry.key,
        customerName: customerLoans.first.customerName,
        customerMobile: customerLoans.first.customerMobile,
        customerCity: customerLoans.first.customerCity,
        loans: List.unmodifiable(customerLoans),
      );
    }).toList()
      ..sort((a, b) => GirviTicketNumberOrder.compareNewestFirst(
            a.loans.first.loan.ticketNo,
            b.loans.first.loan.ticketNo,
          ));

    return List.unmodifiable(accounts);
  }

  void _syncSelectionWithFilteredResults() {
    final customerId = _selectedCustomerId;
    if (customerId == null) return;

    final customerVisible = _filteredCustomerAccounts.any(
      (account) => account.customerId == customerId,
    );
    if (!customerVisible) {
      _selectedCustomerId = null;
      _clearSelectedLoan(clearCustomer: false);
      return;
    }

    final selectedLoanId = _selectedLoan?.loan.id;
    if (selectedLoanId == null) return;

    final loanVisible = _filteredLoans.any(
      (item) => item.loan.id == selectedLoanId,
    );
    if (!loanVisible) {
      _clearSelectedLoan(clearCustomer: false);
    }
  }

  void _clearSelectedLoan({required bool clearCustomer}) {
    if (clearCustomer) _selectedCustomerId = null;
    _selectedLoan = null;
    _payments = [];
    _ledgerBalances = const {};
    _resetEmptyForm();
  }

  void _resetFormFromLoan(GirviLoanWithCustomer account) {
    final loan = account.loan;
    _paymentType = loan.girviStatus == GirviStatus.readyForDelivery
        ? GirviPaymentType.fullRelease
        : GirviPaymentType.interest;
    _paymentMode = GirviPaymentMode.cash;
    _bankAccountId = null;
    _paymentDate = DateTime.now();
    _amountInput = '';
    _releasePrincipalInput = '';
    _releaseInterestInput = '';
    _releaseDiscountInput = '';
    _expectedDeliveryDate = loan.expectedDeliveryDate ?? DateTime.now();
    _notes = '';
    _paymentReferenceNo = '';
  }

  void _resetEmptyForm() {
    _paymentType = GirviPaymentType.interest;
    _paymentMode = GirviPaymentMode.cash;
    _bankAccountId = null;
    _paymentDate = DateTime.now();
    _amountInput = '';
    _releasePrincipalInput = '';
    _releaseInterestInput = '';
    _releaseDiscountInput = '';
    _paymentReferenceNo = '';
    _notes = '';
    _expectedDeliveryDate = DateTime.now();
  }

  String _formatAmountInput(double value) {
    if (value <= 0) return '';
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  void _fillReleaseSettlementForDiscount(double discount) {
    final interestDiscount =
        discount.clamp(0.0, netInterestDueForSelected).toDouble();
    _releaseInterestInput = _formatAmountInput(
      netInterestDueForSelected - interestDiscount,
    );
    _releasePrincipalInput = _formatAmountInput(releasePrincipalDueForSelected);
  }
}
