part of 'purchase_entry_controller.dart';

extension _PurchaseEntrySeller on PurchaseEntryController {
  Future<void> _runSearchCustomers(String query) async {
    final term = query.trim().toLowerCase();
    if (term.isEmpty) {
      clearCounterpartySuggestions();
      return;
    }

    if (selectedCustomer != null) {
      final matchesName = nameCtrl.text.trim() == selectedCustomer!.name;
      final matchesMobile = mobileCtrl.text.trim() == selectedCustomer!.mobile;
      if (matchesName || matchesMobile) {
        return;
      }
      selectedCustomer = null;
    }

    try {
      final rows = await _db.select(_db.customers).get();
      final isNumeric = RegExp(r'^\d+$').hasMatch(term);

      final matched = isNumeric
          ? rows
              .where((row) => row.mobile.toLowerCase().contains(term))
              .toList()
          : FuzzySearchHelper.searchObjects(
              items: rows,
              query: term,
              getSearchText: (row) => '${row.name} ${row.mobile}',
              maxResults: 8,
              threshold: 0.30,
            );

      customerSuggestions = matched
          .map(
            (row) => CustomerListItemModel(
              id: row.id,
              name: row.name,
              mobile: CustomerContactValue.displayMobile(row.mobile),
              city: _formatSellerEntryAddress(row),
              panNumber: row.panNumber ?? '',
              type: CustomerType.fromString(row.type),
              billCount: 0,
              createdAt: row.createdAt,
              initials: CustomerListItemModel.buildInitials(row.name),
            ),
          )
          .toList();
      counterpartNotFound = customerSuggestions.isEmpty;
    } catch (error) {
      AppLogger.debug('Purchase customer search failed: $error');
      customerSuggestions = [];
      counterpartNotFound = false;
    }
    notifyListeners();
  }

  Future<void> _runSelectCustomer(CustomerListItemModel customer) async {
    selectedCustomer = customer;
    customerSuggestions = [];
    counterpartNotFound = false;

    final fullRow = await (_db.select(
      _db.customers,
    )..where((tbl) => tbl.id.equals(customer.id)))
        .getSingleOrNull();

    nameCtrl.text = customer.name;
    mobileCtrl.text = customer.mobile;
    cityCtrl.text =
        fullRow == null ? customer.city : _formatSellerEntryAddress(fullRow);
    panCtrl.text = _primaryIdentityNumber(fullRow);
    notifyListeners();
  }

  Future<bool> _runQuickCreateSeller() async {
    final enteredName = nameCtrl.text.trim();
    final enteredMobile = mobileCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final enteredAddress = cityCtrl.text.trim();
    final enteredIdentity = panCtrl.text.trim().toUpperCase();

    if (enteredName.isEmpty && enteredMobile.isEmpty) {
      return false;
    }
    if (enteredMobile.isNotEmpty && enteredMobile.length != 10) {
      return false;
    }

    try {
      if (enteredMobile.isNotEmpty) {
        final existing = await (_db.select(_db.customers)
              ..where((tbl) => tbl.mobile.equals(enteredMobile)))
            .getSingleOrNull();
        if (existing != null) {
          await selectCustomer(_customerListItemFromRow(existing));
          return true;
        }
      }

      final displayName = enteredName.isNotEmpty
          ? enteredName
          : 'Seller ${enteredMobile.substring(enteredMobile.length - 4)}';
      final identity = _sellerIdentityValues(enteredIdentity);
      final id = await _db.into(_db.customers).insert(
            CustomersCompanion(
              name: Value(displayName),
              firstName: Value(displayName),
              mobile: Value(CustomerContactValue.storageMobile(enteredMobile)),
              city: Value(enteredAddress.isEmpty ? null : enteredAddress),
              addressLine1:
                  Value(enteredAddress.isEmpty ? null : enteredAddress),
              panNumber: Value(identity.panNumber),
              idProofType: Value(identity.idProofType),
              idProofNumber: Value(identity.idProofNumber),
              type: const Value('Standard'),
              customerTier: const Value('Standard'),
              notes: const Value('Created from Customer Metal Purchase.'),
            ),
          );

      final row = await (_db.select(_db.customers)
            ..where((tbl) => tbl.id.equals(id)))
          .getSingleOrNull();
      if (row == null) {
        return false;
      }

      await selectCustomer(_customerListItemFromRow(row));
      return true;
    } catch (error) {
      AppLogger.debug('PurchaseEntryController.quickCreateSeller: $error');
      return false;
    }
  }

  CustomerListItemModel _customerListItemFromRow(Customer row) {
    return CustomerListItemModel(
      id: row.id,
      name: row.name,
      mobile: CustomerContactValue.displayMobile(row.mobile),
      city: _formatSellerEntryAddress(row),
      panNumber: row.panNumber ?? '',
      type: CustomerType.fromString(row.type),
      billCount: 0,
      createdAt: row.createdAt,
      initials: CustomerListItemModel.buildInitials(row.name),
    );
  }

  _SellerIdentityValues _sellerIdentityValues(String value) {
    if (value.isEmpty) {
      return const _SellerIdentityValues();
    }
    final panPattern = RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$');
    if (panPattern.hasMatch(value)) {
      return _SellerIdentityValues(panNumber: value);
    }
    final digitsOnly = value.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.length == 12) {
      return _SellerIdentityValues(
        idProofType: 'Aadhaar',
        idProofNumber: digitsOnly,
      );
    }
    return _SellerIdentityValues(idProofNumber: value);
  }

  String _formatSellerEntryAddress(Customer customer) {
    return [
      customer.addressLine1,
      customer.addressLine2,
    ]
        .map((value) => value?.trim() ?? '')
        .where((value) => value.isNotEmpty)
        .join(', ');
  }

  String _primaryIdentityNumber(Customer? customer) {
    if (customer == null) {
      return '';
    }
    final pan = customer.panNumber?.trim().toUpperCase() ?? '';
    if (pan.isNotEmpty) {
      return pan;
    }
    return customer.idProofNumber?.trim().toUpperCase() ?? '';
  }

  void _runClearCounterpartySuggestions() {
    customerSuggestions = [];
    counterpartNotFound = false;
    notifyListeners();
  }

  void _runClearCounterpartySelection({bool clearFields = false}) {
    selectedCustomer = null;
    counterpartNotFound = false;
    if (clearFields) {
      mobileCtrl.clear();
      nameCtrl.clear();
      cityCtrl.clear();
      panCtrl.clear();
    }
    notifyListeners();
  }

  double _sumByMetal(PurchaseMetalType metal) {
    return items
        .where((item) => item.metal == metal)
        .fold(0.0, (sum, item) => sum + item.totalValue);
  }

  double _fineByMetal(PurchaseMetalType metal) {
    return items
        .where((item) => item.metal == metal)
        .fold(0.0, (sum, item) => sum + item.fineWt);
  }
}
