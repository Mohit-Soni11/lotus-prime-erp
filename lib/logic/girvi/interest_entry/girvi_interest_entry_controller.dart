import 'package:flutter/foundation.dart';

import '../../../core/logging/app_logger.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import '../../../models/girvi/girvi_enums.dart';
import '../../../models/girvi/girvi_loan_model.dart';
import '../../../repositories/girvi/girvi_repository.dart';
import 'girvi_customer_girvi_account.dart';
import 'girvi_ledger_balance_service.dart';
import '../girvi_ticket_number_order.dart';

export 'girvi_customer_girvi_account.dart';
part 'girvi_interest_entry_loan_selection.dart';
part 'girvi_interest_entry_payment.dart';

class GirviInterestEntryController extends ChangeNotifier {
  void _publishChange() => notifyListeners();

  final GirviRepository _repo;

  GirviInterestEntryController(AppDatabase db) : _repo = GirviRepository(db);

  List<GirviLoanWithCustomer> _allLoans = [];
  List<GirviLoanWithCustomer> _filteredLoans = [];
  List<GirviCustomerGirviAccount> _customerAccounts = [];
  List<GirviCustomerGirviAccount> _filteredCustomerAccounts = [];
  List<GirviPaymentModel> _payments = [];
  Map<int, GirviLedgerBalance> _ledgerBalances = const {};
  GirviLoanWithCustomer? _selectedLoan;
  int? _selectedCustomerId;

  GirviPaymentType _paymentType = GirviPaymentType.interest;
  GirviPaymentMode _paymentMode = GirviPaymentMode.cash;
  int? _bankAccountId;
  DateTime _paymentDate = DateTime.now();
  String _searchQuery = '';
  String _amountInput = '';
  String _releasePrincipalInput = '';
  String _releaseInterestInput = '';
  String _releaseDiscountInput = '';
  String _paymentReferenceNo = '';
  String _notes = '';
  DateTime _expectedDeliveryDate = DateTime.now();

  bool _isLoading = true;
  bool _isSaving = false;
  String? _errorMessage;
  String? _successMessage;

  List<GirviLoanWithCustomer> get loans => _filteredLoans;
  List<GirviCustomerGirviAccount> get customerAccounts =>
      _filteredCustomerAccounts;
  List<GirviPaymentModel> get payments => _payments;
  Map<int, GirviLedgerBalance> get ledgerBalances => _ledgerBalances;
  GirviLoanWithCustomer? get selectedLoan => _selectedLoan;
  int? get selectedCustomerId => _selectedCustomerId;
  GirviPaymentType get paymentType => _paymentType;
  GirviPaymentMode get paymentMode => _paymentMode;
  int? get bankAccountId => _bankAccountId;
  DateTime get paymentDate => _paymentDate;
  String get amountInput => _amountInput;
  String get releasePrincipalInput => _releasePrincipalInput;
  String get releaseInterestInput => _releaseInterestInput;
  String get releaseDiscountInput => _releaseDiscountInput;
  String get notes => _notes;
  DateTime get expectedDeliveryDate => _expectedDeliveryDate;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;

  bool get hasLoans => _allLoans.isNotEmpty;
  int get openCustomerCount => _customerAccounts.length;
  int get openTicketCount => _allLoans.length;
  bool get hasCustomerAccounts => _customerAccounts.isNotEmpty;
  GirviCustomerGirviAccount? get selectedCustomerAccount {
    final id = _selectedCustomerId;
    if (id == null) return null;
    for (final account in _filteredCustomerAccounts) {
      if (account.customerId == id) return account;
    }
    for (final account in _customerAccounts) {
      if (account.customerId == id) return account;
    }
    return null;
  }

  double get amount => double.tryParse(_amountInput) ?? 0.0;
  double get releasePrincipalReceived =>
      _paymentType == GirviPaymentType.fullRelease
          ? releasePrincipalDueForSelected
          : double.tryParse(_releasePrincipalInput) ?? 0.0;
  double get releaseInterestReceived =>
      double.tryParse(_releaseInterestInput) ?? 0.0;
  double get releaseDiscount => double.tryParse(_releaseDiscountInput) ?? 0.0;
  double get releaseEntryTotal =>
      releasePrincipalReceived + releaseInterestReceived;
  double get releaseSettlementValue => releaseEntryTotal + releaseDiscount;
  bool get isInterestEntry => _paymentType == GirviPaymentType.interest;

  double get totalCollectedForSelected =>
      _payments.fold<double>(0, (sum, item) => sum + item.amount);

  double get principalRepaidForSelected => _payments.fold<double>(0, (
        sum,
        item,
      ) {
        if (item.type == GirviPaymentType.partialPrincipal) {
          return sum + item.amount;
        }
        if ((item.type == GirviPaymentType.interest ||
                item.type == GirviPaymentType.partialInterest) &&
            item.principalComponent > 0) {
          return sum + item.principalComponent;
        }
        return sum;
      });

  double get interestCollectedForSelected =>
      _payments.fold<double>(0, (sum, item) {
        if (item.type == GirviPaymentType.interest ||
            item.type == GirviPaymentType.partialInterest) {
          final hasSplitComponents =
              item.interestComponent > 0 || item.principalComponent > 0;
          return sum +
              (hasSplitComponents ? item.interestComponent : item.amount);
        }
        if (item.type == GirviPaymentType.fullRelease) {
          return sum + item.interestComponent;
        }
        return sum;
      });

  double get releasePrincipalCollectedForSelected => _payments
      .where((item) => item.type == GirviPaymentType.fullRelease)
      .fold<double>(0, (sum, item) => sum + item.principalComponent);

  double get releaseInterestCollectedForSelected => _payments
      .where((item) => item.type == GirviPaymentType.fullRelease)
      .fold<double>(0, (sum, item) => sum + item.interestComponent);

  double get releasePrincipalDiscountForSelected => _payments
      .where((item) => item.type == GirviPaymentType.fullRelease)
      .fold<double>(
        0,
        (sum, item) => sum + item.principalDiscountComponent,
      );

  double get releaseInterestDiscountForSelected => _payments
      .where((item) => item.type == GirviPaymentType.fullRelease)
      .fold<double>(
        0,
        (sum, item) => sum + item.interestDiscountComponent,
      );

  double get releaseDiscountForSelected =>
      releasePrincipalDiscountForSelected + releaseInterestDiscountForSelected;

  GirviInterestQuote? get selectedInterestQuote =>
      _selectedLoan?.interestQuoteAt(_paymentDate);

  double get grossInterestAccruedForSelected {
    return selectedInterestQuote?.grossInterest ?? 0;
  }

  double get netInterestDueForSelected {
    return selectedInterestQuote?.interestOutstanding ?? 0;
  }

  double get advanceInterestCreditForSelected {
    return selectedInterestQuote?.advanceInterestCredit ?? 0;
  }

  double get releaseTotalDueForSelected {
    return releasePrincipalDueForSelected + netInterestDueForSelected;
  }

  double get releasePrincipalDueForSelected {
    return _selectedLoan?.principalDue ?? 0;
  }

  bool get isReadyForDelivery =>
      _selectedLoan?.loan.girviStatus == GirviStatus.readyForDelivery;

  double get principalDisbursedForSelected {
    return _selectedLoan?.originalPrincipal ?? 0;
  }

  List<GirviPaymentType> get entryPaymentTypes => const [
        GirviPaymentType.interest,
        GirviPaymentType.fullRelease,
      ];

  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repo.syncOverdueStatus();
      await _repo.syncSettlementStatus();
      await _loadLoans();
      _applySearch();
      _clearSelectedLoan(clearCustomer: true);
    } catch (e) {
      AppLogger.debug('GirviInterestEntryController.load error: $e');
      _errorMessage = 'Unable to load girvi interest entries.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> refresh() async {
    final selectedId = _selectedLoan?.loan.id;
    await _repo.syncSettlementStatus();
    await _reloadAfterMutation(selectedId: selectedId, keepMessages: true);
  }

  void selectCustomerAccount(GirviCustomerGirviAccount account) {
    final sameCustomer = _selectedCustomerId == account.customerId;
    _selectedCustomerId = account.customerId;
    if (!sameCustomer) {
      _clearSelectedLoan(clearCustomer: false);
    }
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  Future<void> selectLoan(GirviLoanWithCustomer data) async {
    _selectedCustomerId = data.loan.customerId;
    await _setSelectedLoan(data);
  }

  Future<bool> selectLoanByTicketNo(String ticketNo) async {
    final normalizedTicketNo = ticketNo.trim().toLowerCase();
    if (normalizedTicketNo.isEmpty) return false;

    GirviLoanWithCustomer? match;
    for (final item in _allLoans) {
      if (item.loan.ticketNo.toLowerCase() == normalizedTicketNo) {
        match = item;
        break;
      }
    }

    _searchQuery = normalizedTicketNo;
    _applySearch();

    if (match == null) {
      _errorMessage = 'Selected girvi ticket is not available for payment.';
      notifyListeners();
      return false;
    }

    await _setSelectedLoan(match);
    return true;
  }

  void showBillSelectionForSelectedCustomer() {
    if (_selectedCustomerId == null) return;
    _clearSelectedLoan(clearCustomer: false);
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  void onSearchChanged(String query) {
    _searchQuery = query.trim().toLowerCase();
    _applySearch();
    notifyListeners();
  }

  void setPaymentType(GirviPaymentType value) {
    _paymentType = value;
    _errorMessage = null;
    _successMessage = null;

    if (value == GirviPaymentType.interest) {
      _amountInput = '';
    } else if (value == GirviPaymentType.fullRelease) {
      _releaseDiscountInput = '';
      _releasePrincipalInput =
          _formatAmountInput(releasePrincipalDueForSelected);
      _releaseInterestInput = _formatAmountInput(netInterestDueForSelected);
      _expectedDeliveryDate =
          _selectedLoan?.loan.expectedDeliveryDate ?? DateTime.now();
    }

    notifyListeners();
  }

  void setPaymentMode(GirviPaymentMode value) {
    _paymentMode = value;
    if (value == GirviPaymentMode.cash) _bankAccountId = null;
    notifyListeners();
  }

  void setBankAccountId(int? value) {
    _bankAccountId = value;
    notifyListeners();
  }

  void setPaymentDate(DateTime value) {
    _paymentDate = value;
    if (_paymentType == GirviPaymentType.fullRelease && !isReadyForDelivery) {
      _fillReleaseSettlementForDiscount(releaseDiscount);
    }
    notifyListeners();
  }

  void onAmountChanged(String value) {
    _amountInput = value;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  void onReleasePrincipalChanged(String value) {
    if (_paymentType == GirviPaymentType.fullRelease) {
      _releasePrincipalInput =
          _formatAmountInput(releasePrincipalDueForSelected);
    } else {
      _releasePrincipalInput = value;
    }
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  void onReleaseInterestChanged(String value) {
    _releaseInterestInput = value;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  void onReleaseDiscountChanged(String value) {
    _releaseDiscountInput = value;
    final discount = releaseDiscount;
    if (discount >= 0 && discount <= netInterestDueForSelected) {
      _fillReleaseSettlementForDiscount(discount);
    }
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();
  }

  void fillFullReleaseSettlement() {
    final discount =
        releaseDiscount.clamp(0.0, netInterestDueForSelected).toDouble();
    _fillReleaseSettlementForDiscount(discount);
    notifyListeners();
  }

  void setExpectedDeliveryDate(DateTime value) {
    _expectedDeliveryDate = value;
    notifyListeners();
  }

  void onNotesChanged(String value) {
    _notes = value;
    notifyListeners();
  }

  Future<bool> recordPayment() => _runRecordPayment();
}
