// =============================================================================
// FILE        : select_customer_dialog.dart
// MODULE      : Girvi / Pawn
// LAYER       : UI / Shared Dialog
// DESCRIPTION : Bottom-sheet dialog to search and select a customer.
//               Queries the Customers table, supports live search.
// =============================================================================

import 'dart:async';

import 'package:lotus_erp/repositories/girvi/girvi_lookup_repository.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/logging/app_logger.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import '../../../theme/girvi/girvi_theme.dart';
import '../../customer/add_customer/add_customer_screen.dart';
part 'select_customer_dialog_results.dart';

class SelectCustomerDialog extends StatefulWidget {
  final AppDatabase? db;
  final void Function(Customer) onSelected;

  const SelectCustomerDialog({
    super.key,
    required this.onSelected,
    required AppDatabase this.db,
  }) : lookups = null;
  final GirviLookupRepository? lookups;
  const SelectCustomerDialog.withLookups({
    super.key,
    required GirviLookupRepository this.lookups,
    required this.onSelected,
  }) : db = null;

  @override
  State<SelectCustomerDialog> createState() => _SelectCustomerDialogState();
}

class _SelectCustomerDialogState extends State<SelectCustomerDialog> {
  static const Duration _customerLoadTimeout = Duration(seconds: 8);

  final _searchCtrl = TextEditingController();
  final Set<Timer> _loadTimeoutTimers = <Timer>{};
  List<Customer> _all = [];
  List<Customer> _filtered = [];
  bool _loading = true;
  String? _loadError;

  @override
  void initState() {
    super.initState();
    _loadCustomers();
    _searchCtrl.addListener(_onSearch);
  }

  @override
  void dispose() {
    _searchCtrl.removeListener(_onSearch);
    _searchCtrl.dispose();
    for (final timer in _loadTimeoutTimers) {
      timer.cancel();
    }
    _loadTimeoutTimers.clear();
    super.dispose();
  }

  Future<void> _loadCustomers() async {
    if (mounted && !_loading) {
      setState(() {
        _loading = true;
        _loadError = null;
      });
    }

    try {
      final list = await _fetchCustomers();
      if (!mounted) return;
      setState(() {
        _all = list;
        _filtered = _filterCustomers(list);
        _loading = false;
        _loadError = null;
      });
    } on TimeoutException catch (error, stackTrace) {
      AppLogger.debug(
        'SelectCustomerDialog customer load timed out',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      setState(() {
        _all = [];
        _filtered = [];
        _loading = false;
        _loadError =
            'Customer list is taking longer than expected. Check the database connection and retry.';
      });
    } catch (error, stackTrace) {
      AppLogger.debug(
        'SelectCustomerDialog customer load failed',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      setState(() {
        _all = [];
        _filtered = [];
        _loading = false;
        _loadError = 'Customer list could not be loaded. Please try again.';
      });
    }
  }

  Future<List<Customer>> _fetchCustomers() {
    final query =
        (widget.lookups ?? GirviLookupRepository(widget.db!)).customersByName();
    final completer = Completer<List<Customer>>();
    var completed = false;

    late final Timer timeoutTimer;
    void completeOnce(void Function() complete) {
      if (completed) return;
      completed = true;
      timeoutTimer.cancel();
      _loadTimeoutTimers.remove(timeoutTimer);
      complete();
    }

    timeoutTimer = Timer(_customerLoadTimeout, () {
      completeOnce(
        () => completer.completeError(
          TimeoutException(
            'Customer list load timed out.',
            _customerLoadTimeout,
          ),
        ),
      );
    });
    _loadTimeoutTimers.add(timeoutTimer);

    query.then(
      (customers) => completeOnce(() => completer.complete(customers)),
      onError: (Object error, StackTrace stackTrace) => completeOnce(
        () => completer.completeError(error, stackTrace),
      ),
    );
    return completer.future;
  }

  List<Customer> _filterCustomers(List<Customer> customers) {
    final q = _searchCtrl.text.toLowerCase().trim();
    return q.isEmpty
        ? customers
        : customers.where((c) {
            final address = _customerAddress(c).toLowerCase();
            return c.name.toLowerCase().contains(q) ||
                c.mobile.contains(q) ||
                (c.city?.toLowerCase().contains(q) ?? false) ||
                address.contains(q);
          }).toList();
  }

  void _onSearch() {
    if (!mounted) return;
    setState(() {
      _filtered = _filterCustomers(_all);
    });
  }

  String get _query => _searchCtrl.text.trim();

  String get _digitsFromQuery => _query.replaceAll(RegExp(r'[^0-9]'), '');

  String get _suggestedName {
    final text = _query.replaceAll(RegExp(r'[0-9]'), '').trim();
    return text.length >= 2 ? text : '';
  }

  String get _suggestedMobile {
    final digits = _digitsFromQuery;
    if (digits.length >= 10) return digits.substring(digits.length - 10);
    return digits;
  }

  String _customerAddress(Customer customer) {
    final parts = <String>[
      customer.addressLine1 ?? '',
      customer.addressLine2 ?? '',
      customer.city ?? '',
    ].map((part) => part.trim()).where((part) => part.isNotEmpty).toList();
    final unique = <String>[];
    for (final part in parts) {
      if (!unique.any((value) => value.toLowerCase() == part.toLowerCase())) {
        unique.add(part);
      }
    }
    return unique.join(', ');
  }

  Future<void> _openAddCustomerScreen() async {
    final lastCustomerId = _all.fold<int>(
        0, (maxId, customer) => customer.id > maxId ? customer.id : maxId);
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (addCustomerContext) => AddCustomerScreen(
          initialName: _suggestedName,
          initialMobile: _suggestedMobile,
          onBack: () => Navigator.of(addCustomerContext).pop(false),
          onSaved: () => Navigator.of(addCustomerContext).pop(true),
        ),
      ),
    );
    if (created != true || !mounted) return;

    try {
      setState(() {
        _loading = true;
        _loadError = null;
      });
      final customers = await _fetchCustomers();
      if (!mounted) return;

      final newlyCreated = customers
          .where((customer) => customer.id > lastCustomerId)
          .toList()
        ..sort((a, b) => b.id.compareTo(a.id));

      setState(() {
        _all = customers;
        _filtered = _filterCustomers(customers);
        _loading = false;
      });

      if (newlyCreated.isNotEmpty) {
        widget.onSelected(newlyCreated.first);
      }
    } on TimeoutException catch (error, stackTrace) {
      AppLogger.debug(
        'SelectCustomerDialog customer refresh timed out',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError =
            'Customer list is taking longer than expected. Check the database connection and retry.';
      });
    } catch (error, stackTrace) {
      AppLogger.debug(
        'SelectCustomerDialog customer refresh failed',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = 'Customer list could not be refreshed. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: GirviColors.cardBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 10),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: GirviColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(children: [
                const Icon(GirviIcons.customer,
                    color: GirviColors.accentCustomer),
                const SizedBox(width: 10),
                Text('Select Customer',
                    style: GoogleFonts.manrope(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        color: GirviColors.textDark)),
                const Spacer(),
                TextButton.icon(
                  onPressed: _openAddCustomerScreen,
                  icon: const Icon(Icons.person_add_alt_1_rounded, size: 16),
                  label: const Text('Add New Customer'),
                  style: TextButton.styleFrom(
                    foregroundColor: GirviColors.textDark,
                    textStyle: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: const Icon(Icons.close_rounded,
                      color: GirviColors.textMuted),
                ),
              ]),
            ),
            // Search
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Container(
                decoration: GirviStyles.inputNormal,
                child: TextField(
                  controller: _searchCtrl,
                  autofocus: true,
                  style: GirviStyles.fieldInput,
                  decoration: InputDecoration(
                    hintText: 'Search by name, mobile, city or address...',
                    hintStyle: GirviStyles.fieldHint,
                    prefixIcon: const Icon(GirviIcons.search,
                        color: GirviColors.textDark, size: 18),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ),
            const Divider(height: 1, color: GirviColors.divider),
            // List
            Expanded(
              child: _loading
                  ? const Center(child: _CustomerLoadingCard())
                  : _loadError != null
                      ? Center(
                          child: _CustomerLoadErrorCard(
                            message: _loadError!,
                            onRetry: _loadCustomers,
                          ),
                        )
                      : _filtered.isEmpty
                          ? Center(
                              child: _NoCustomerFoundCard(
                                query: _query,
                                onAdd: _openAddCustomerScreen,
                              ),
                            )
                          : ListView.separated(
                              controller: scrollCtrl,
                              itemCount: _filtered.length,
                              padding:
                                  const EdgeInsets.fromLTRB(16, 10, 16, 18),
                              separatorBuilder: (_, __) =>
                                  const SizedBox(height: 8),
                              itemBuilder: (_, i) {
                                final c = _filtered[i];
                                return _CustomerResultTile(
                                  customer: c,
                                  address: _customerAddress(c),
                                  onTap: () => widget.onSelected(c),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
