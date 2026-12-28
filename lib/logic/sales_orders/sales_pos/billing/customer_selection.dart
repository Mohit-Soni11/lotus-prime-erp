part of '../pos_billing_controller.dart';

extension _CustomerSelection on PosBillingController {
  bool get _canQuickAddCustomer {
    if (selectedCustomer != null) return false;
    final cleanMobile = mobileCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final hasName = nameCtrl.text.trim().isNotEmpty;
    final hasValidPendingMobile =
        cleanMobile.length == 10 && _pendingQuickAddMobile == cleanMobile;
    return hasValidPendingMobile || (customerNotFound && hasName);
  }

  Future<void> _searchCustomersByName(String query) async {
    final term = query.toLowerCase().trim();

    //  Search begins as soon as the field contains a value.
    if (term.isEmpty) {
      customerSuggestions = [];
      customerNotFound = false;
      notifyListeners();
      return;
    }

    // Skip lookup when a customer is already selected.
    if (selectedCustomer != null) return;

    try {
      // Load customers from the local database.
      final rows = await _db.select(_db.customers).get();
      if (_isDisposed) return;

      // Mobile input uses substring matching.
      // Name input uses fuzzy matching.
      final bool isNumeric = RegExp(r'^\d+$').hasMatch(term);

      List<Customer> matched;

      if (isNumeric) {
        //  Match customer mobile numbers by substring.
        matched = rows
            .where((row) => CustomerContactValue.displayMobile(row.mobile)
                .toLowerCase()
                .contains(term))
            .toList();
        final exactMobileExists = rows.any(
          (row) => CustomerContactValue.displayMobile(row.mobile) == term,
        );
        _pendingQuickAddMobile =
            term.length == 10 && !exactMobileExists ? term : '';
      } else {
        //  Match customer names using fuzzy search.
        matched = FuzzySearchHelper.searchObjects(
          items: rows,
          query: term,
          getSearchText: (row) =>
              '${row.name} ${CustomerContactValue.displayMobile(row.mobile)}',
          maxResults: 8,
          threshold: 0.30,
        );
      }

      customerSuggestions =
          matched.map(_customerListItemFromRow).toList(growable: false);

      //  Show the not-found state when no customers match.
      customerNotFound =
          customerSuggestions.isEmpty || _pendingQuickAddMobile.isNotEmpty;
    } catch (e) {
      customerSuggestions = [];
      customerNotFound = false;
    }
    notifyListeners();
  }

  void _selectCustomer(CustomerListItemModel customer) {
    if (selectedCustomer?.id != customer.id) _recipientDetailsRequested = false;
    selectedCustomer = customer;
    nameCtrl.text = customer.name;
    mobileCtrl.text = customer.mobile;
    cityCtrl.text = customer.city;
    panCtrl.text = customer.panCardNumber;
    gstCtrl.text = customer.gstNumber.trim().toUpperCase();
    _setPlaceOfSupplyFromCustomer(
      stateText: customer.state,
      gstin: customer.gstNumber,
      notify: false,
    );
    customerSuggestions = [];
    customerNotFound = false;
    _pendingQuickAddMobile = '';
    customerHistory = null;
    notifyListeners();

    //  Fetch customer history in the background.
    _fetchCustomerHistory(customer.id);
  }

  Future<void> _selectCustomerByMobile(String mobile) async {
    final digitsOnly = mobile.replaceAll(RegExp(r'[^0-9]'), '');
    final cleanMobile = digitsOnly.length > 10
        ? digitsOnly.substring(digitsOnly.length - 10)
        : digitsOnly;
    if (cleanMobile.isEmpty) {
      return;
    }

    try {
      final row = await (_db.select(_db.customers)
            ..where((tbl) => tbl.mobile.equals(cleanMobile)))
          .getSingleOrNull();
      if (_isDisposed) return;
      if (row == null) {
        await searchCustomersByName(cleanMobile);
        return;
      }
      selectCustomer(_customerListItemFromRow(row));
    } catch (_) {
      await searchCustomersByName(cleanMobile);
    }
  }

  Future<bool> _quickCreateCustomer() async {
    final enteredName = nameCtrl.text.trim();
    final enteredMobile = mobileCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final enteredAddress = cityCtrl.text.trim();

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
          selectCustomer(_customerListItemFromRow(existing));
          return true;
        }
      }

      final displayName = enteredName.isNotEmpty
          ? enteredName
          : 'Customer ${enteredMobile.substring(enteredMobile.length - 4)}';
      final mobileValue = CustomerContactValue.storageMobile(enteredMobile);

      final id = await _db.into(_db.customers).insert(
            CustomersCompanion(
              name: Value(displayName),
              firstName: Value(displayName),
              mobile: Value(mobileValue),
              city: Value(enteredAddress.isEmpty ? null : enteredAddress),
              addressLine1:
                  Value(enteredAddress.isEmpty ? null : enteredAddress),
              state:
                  Value(placeOfSupplyName.isEmpty ? null : placeOfSupplyName),
              panNumber: Value(_nullableUpper(panCtrl.text)),
              gstNumber: Value(_nullableUpper(gstCtrl.text)),
              type: const Value('Standard'),
              customerTier: const Value('Standard'),
              notes: enteredMobile.isEmpty
                  ? const Value(
                      'Created from New Sales quick add without mobile number.')
                  : const Value.absent(),
            ),
          );

      final row = await (_db.select(_db.customers)
            ..where((tbl) => tbl.id.equals(id)))
          .getSingleOrNull();
      if (row == null) return false;

      selectedCustomer = CustomerListItemModel(
        id: row.id,
        name: row.name,
        mobile: CustomerContactValue.displayMobile(row.mobile),
        city: _customerAddressSummary(row),
        state: row.state ?? '',
        gstNumber: row.gstNumber ?? '',
        panNumber: row.panNumber ?? '',
        idProofType: row.idProofType ?? '',
        idProofNumber: row.idProofNumber ?? '',
        type: CustomerType.fromString(row.type),
        billCount: 0,
        createdAt: row.createdAt,
        initials: CustomerListItemModel.buildInitials(row.name),
      );
      nameCtrl.text = selectedCustomer!.name;
      mobileCtrl.text = selectedCustomer!.mobile;
      cityCtrl.text = selectedCustomer!.city;
      customerSuggestions = [];
      customerNotFound = false;
      _pendingQuickAddMobile = '';
      customerHistory = null;
      notifyListeners();
      unawaited(_fetchCustomerHistory(row.id));
      return true;
    } catch (_) {
      return false;
    }
  }

  CustomerListItemModel _customerListItemFromRow(Customer row) {
    final name = row.name;
    return CustomerListItemModel(
      id: row.id,
      name: name,
      mobile: CustomerContactValue.displayMobile(row.mobile),
      city: _customerAddressSummary(row),
      state: row.state ?? '',
      gstNumber: row.gstNumber ?? '',
      panNumber: row.panNumber ?? '',
      idProofType: row.idProofType ?? '',
      idProofNumber: row.idProofNumber ?? '',
      type: CustomerType.fromString(row.type),
      billCount: 0,
      createdAt: row.createdAt,
      initials: CustomerListItemModel.buildInitials(name),
    );
  }

  String _customerAddressSummary(Customer row) {
    final parts = <String>[
      row.addressLine1 ?? '',
      row.addressLine2 ?? '',
      row.city ?? '',
      row.state ?? '',
      row.pincode ?? '',
      row.country.trim().toLowerCase() == 'india' ? '' : row.country,
    ];
    final uniqueParts = <String>[];
    for (final part in parts) {
      final clean = part.trim();
      if (clean.isNotEmpty && !uniqueParts.contains(clean)) {
        uniqueParts.add(clean);
      }
    }
    return uniqueParts.join(', ');
  }

  String? _nullableUpper(String value) {
    final clean = value.trim().toUpperCase();
    return clean.isEmpty ? null : clean;
  }

  void _ensureDefaultPlaceOfSupply({required bool notify}) {
    if (_placeOfSupplyStateCode.isNotEmpty) return;
    _applyPlaceOfSupplyStateCode(_shopStateCode, notify: notify);
  }

  void _setPlaceOfSupplyFromCustomer({
    required String stateText,
    required String gstin,
    required bool notify,
  }) {
    final code = GstJurisdictionResolver.firstStateCode([
      gstin,
      stateText,
      _shopStateCode,
    ]);
    _applyPlaceOfSupplyStateCode(code, notify: notify);
  }

  void _setPlaceOfSupplyFromSnapshot({
    required String? stateCode,
    required String? placeOfSupply,
    required bool notify,
  }) {
    final code = GstJurisdictionResolver.firstStateCode([
      stateCode,
      placeOfSupply,
      _shopStateCode,
    ]);
    _applyPlaceOfSupplyStateCode(code, notify: notify);
  }

  void _syncPlaceOfSupplyFromGstin() {
    final code = GstJurisdictionResolver.stateCodeFromGstin(gstCtrl.text);
    if (code.isEmpty || code == _placeOfSupplyStateCode) return;
    _applyPlaceOfSupplyStateCode(code, notify: true);
  }

  void _applyPlaceOfSupplyStateCode(String code, {required bool notify}) {
    final cleanCode = GstJurisdictionResolver.stateCodeFromText(code);
    if (cleanCode.isEmpty) return;
    if (_placeOfSupplyStateCode == cleanCode) {
      return;
    }
    _placeOfSupplyStateCode = cleanCode;
    if (notify) {
      notifyListeners();
    }
  }

  //  Fetch bill history, outstanding balance, and last visit details.
  Future<void> _fetchCustomerHistory(int customerId) async {
    isLoadingHistory = true;
    notifyListeners();
    try {
      final profile = await _profileRepo.fetchProfile(customerId);
      if (_isDisposed) return;
      customerHistory = profile;
    } catch (_) {
      customerHistory = null;
    }
    isLoadingHistory = false;
    notifyListeners();
  }

  Future<void> _refreshSelectedCustomerHistory() async {
    final customerId = selectedCustomer?.id ?? customerHistory?.id;
    if (customerId == null) return;
    await _fetchCustomerHistory(customerId);
  }

  void _clearCustomerSuggestions() {
    customerSuggestions = [];
    customerNotFound = false;
    _pendingQuickAddMobile = '';
    notifyListeners();
  }
}
