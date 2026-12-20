part of 'due_collection_entry_controller.dart';

extension _DueCollectionEntrySelection on DueCollectionEntryController {
  void _onSearchChanged() {
    if (_disposed) return;
    final nextQuery = searchCtrl.text.trim();
    if (_searchQuery == nextQuery) return;
    _clearPendingOpenTarget();
    _searchQuery = nextQuery;
    _selectedCustomerKey = null;
    _selectedCustomer = null;
    _selectedBill = null;
    _promiseDate = null;
    amountCtrl.clear();
    discountCtrl.clear();
    _clearReceiptState();
    _applyViewState();
  }

  void _onAmountChanged() {
    if (_disposed) return;
    _amount = double.tryParse(amountCtrl.text.trim().replaceAll(',', '')) ?? 0;
    _clearReceiptState();
    _notifyListeners();
  }

  void _onDiscountChanged() {
    if (_disposed) return;
    _discountAmount =
        double.tryParse(discountCtrl.text.trim().replaceAll(',', '')) ?? 0;
    _clearReceiptState();
    _notifyListeners();
  }

  void _applyViewState() {
    if (_disposed) return;
    var visible = List<DueCollectionBillModel>.from(_allBills);

    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      visible = visible.where((bill) {
        return bill.customerName.toLowerCase().contains(q) ||
            bill.mobile.toLowerCase().contains(q) ||
            bill.billNo.toLowerCase().contains(q) ||
            bill.city.toLowerCase().contains(q) ||
            bill.address.toLowerCase().contains(q);
      }).toList();
    }

    _bills = visible;
    _customers = DueCollectionCustomerModel.groupBills(visible);
    if (!_applyPendingOpenTarget()) {
      _syncCustomerAndBill();
    }
    _stats = DueCollectionStatsModel.fromBills(_allBills, _selectedBill);
    _notifyListeners();
  }

  bool _applyPendingOpenTarget() {
    if (_pendingSelectionApplied ||
        (_pendingCustomerId == null &&
            _clean(_pendingCustomerName).isEmpty &&
            _clean(_pendingMobile).isEmpty &&
            _clean(_pendingBillNo).isEmpty)) {
      return false;
    }

    final target = _findPendingBill();
    if (target == null) return false;

    _pendingSelectionApplied = true;
    _selectedCustomerKey = DueCollectionCustomerModel.keyForBill(target);
    _selectedCustomer = _findCustomerByKey(_selectedCustomerKey!) ??
        _findCustomerContainingBill(target.id);
    _selectedBill = target;
    _successMessage = null;
    _errorMessage = null;
    _clearReceiptState();
    _prepareBillInputs(target);
    return true;
  }

  DueCollectionBillModel? _findPendingBill() {
    final billNo = _clean(_pendingBillNo).toLowerCase();
    if (billNo.isNotEmpty) {
      for (final bill in _bills) {
        if (bill.billNo.trim().toLowerCase() == billNo) return bill;
      }
    }

    final customerId = _pendingCustomerId;
    if (customerId != null) {
      for (final bill in _bills) {
        if (bill.customerId == customerId) return bill;
      }
    }

    final mobile = _clean(_pendingMobile);
    if (mobile.isNotEmpty) {
      for (final bill in _bills) {
        if (bill.mobile.trim() == mobile) return bill;
      }
    }

    final name = _clean(_pendingCustomerName).toLowerCase();
    if (name.isNotEmpty) {
      for (final bill in _bills) {
        if (bill.customerName.trim().toLowerCase() == name) return bill;
      }
    }

    return null;
  }

  void _syncCustomerAndBill() {
    final previousBillId = _selectedBill?.id;
    if (_customers.isEmpty) {
      _selectedCustomer = null;
      _selectedBill = null;
      _selectedCustomerKey = null;
      return;
    }

    if (_selectedCustomerKey == null && previousBillId == null) {
      _selectedCustomer = null;
      _selectedBill = null;
      return;
    }

    DueCollectionCustomerModel? customer;
    if (_selectedCustomerKey != null) {
      customer = _findCustomerByKey(_selectedCustomerKey!);
    }
    if (customer == null && previousBillId != null) {
      customer = _findCustomerContainingBill(previousBillId);
    }
    if (customer == null) {
      _selectedCustomerKey = null;
      _selectedCustomer = null;
      _selectedBill = null;
      return;
    }

    _selectedCustomer = customer;
    _selectedCustomerKey = customer.key;

    DueCollectionBillModel? bill;
    if (previousBillId != null) {
      for (final item in customer.bills) {
        if (item.id == previousBillId) {
          bill = item;
          break;
        }
      }
    }
    bill ??= customer.firstBill;
    _selectedBill = bill;

    if (previousBillId != bill.id || amountCtrl.text.trim().isEmpty) {
      _prepareBillInputs(bill);
    }
  }

  DueCollectionCustomerModel? _findCustomerByKey(String key) {
    for (final customer in _customers) {
      if (customer.key == key) return customer;
    }
    return null;
  }

  DueCollectionCustomerModel? _findCustomerContainingBill(int billId) {
    for (final customer in _customers) {
      for (final bill in customer.bills) {
        if (bill.id == billId) return customer;
      }
    }
    return null;
  }

  void _selectBillInternal(
    DueCollectionBillModel bill, {
    required bool resetInputs,
    required bool notify,
  }) {
    _selectedBill = bill;
    _selectedCustomerKey = DueCollectionCustomerModel.keyForBill(bill);
    _selectedCustomer = _findCustomerByKey(_selectedCustomerKey!) ??
        _findCustomerContainingBill(bill.id) ??
        _selectedCustomer;
    _successMessage = null;
    _errorMessage = null;
    _clearReceiptState();
    if (resetInputs) _prepareBillInputs(bill);
    _stats = DueCollectionStatsModel.fromBills(_allBills, _selectedBill);
    if (notify) _notifyListeners();
  }

  void _prepareBillInputs(DueCollectionBillModel bill) {
    _promiseDate = bill.promiseDate;
    discountCtrl.clear();
    setFullDueAmount();
  }

  void _clearReceiptState() {
    _lastReceiptNo = null;
    _lastCollectedAmount = 0;
    _lastDiscountAmount = 0;
    _lastBalanceDue = 0;
    _lastPaymentModeLabel = null;
    _lastPromiseDate = null;
  }

  void _clearPendingOpenTarget() {
    _pendingCustomerId = null;
    _pendingCustomerName = null;
    _pendingMobile = null;
    _pendingBillNo = null;
    _pendingSelectionApplied = false;
  }

  String _clean(String? value) => value?.trim() ?? '';
}
