import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:lotus_erp/core/logging/app_logger.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/supplier/supplier_enums.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/supplier/supplier_model.dart';
import 'package:lotus_erp/repositories/supplier/supplier_repository.dart';

enum SupplierListState { loading, loaded, empty, error }

class SupplierListLogic extends ChangeNotifier {
  SupplierListLogic({SupplierRepository? repository, AppDatabase? database})
      : _database = database ?? AppDatabase(),
        _repository =
            repository ?? SupplierRepository(database ?? AppDatabase()) {
    _subscription = _database
        .customSelect('SELECT 1', readsFrom: {_database.suppliers})
        .watch()
        .skip(1)
        .map<void>((_) {})
        .listen(
          (_) => refresh(showLoading: false),
          onError: (Object error, StackTrace stack) => AppLogger.error(
            'Supplier list watcher failed.',
            error: error,
            stackTrace: stack,
          ),
        );
    refresh();
  }

  final AppDatabase _database;
  final SupplierRepository _repository;
  late final StreamSubscription<void> _subscription;
  List<SupplierListItemModel>? _source;
  int _total = 0;
  Timer? _debounce;
  bool _busy = false;
  bool _more = false;
  bool get hasMore => _more;
  bool get busy => _busy;
  List<SupplierListItemModel> _visible = const [];
  SupplierListState _state = SupplierListState.loading;
  SupplierFilter _filter = SupplierFilter.all;
  String _query = '';
  String? _error;
  int _requestId = 0;
  bool _disposed = false;

  List<SupplierListItemModel> get suppliers => _visible;
  int get totalSuppliers => _total;
  SupplierListState get state => _state;
  SupplierFilter get activeFilter => _filter;
  bool get isSearching => _query.isNotEmpty;
  String? get errorMessage => _error;

  Future<void> refresh({bool showLoading = true}) async {
    _debounce?.cancel();
    final request = ++_requestId;
    _busy = true;
    if (showLoading || _state == SupplierListState.error) {
      _state = SupplierListState.loading;
      notifyListeners();
    }
    try {
      final count = await _repository.activeCount();
      if (_disposed || request != _requestId) return;
      _total = count;
      final small = count <= SupplierRepository.pageSize;
      final items = await _repository.page(
          query: small ? '' : _query,
          filter: small ? SupplierFilter.all : _filter,
          limit: SupplierRepository.pageSize + 1);
      if (_disposed || request != _requestId) return;
      _error = null;
      _busy = false;
      _source = small && items.length == count ? items : null;
      if (_source != null) {
        _apply();
      } else {
        _accept(items, false);
      }
    } catch (error, stack) {
      if (_disposed || request != _requestId) return;
      _fail(error, stack);
      _state = SupplierListState.error;
    }
    notifyListeners();
  }

  void _fail(Object error, StackTrace stack) {
    AppLogger.error('Supplier list load failed.',
        error: error, stackTrace: stack);
    _busy = false;
    _error = 'Suppliers could not be loaded. Please try again.';
  }

  void _accept(List<SupplierListItemModel> rows, bool append) {
    _more = rows.length > SupplierRepository.pageSize;
    _visible = [
      if (append) ..._visible,
      ...rows.take(SupplierRepository.pageSize)
    ];
    _state =
        _visible.isEmpty ? SupplierListState.empty : SupplierListState.loaded;
  }

  Future<void> loadMore() async {
    if (_disposed || _busy || !_more || _visible.isEmpty) return;
    final request = ++_requestId;
    _busy = true;
    _error = null;
    notifyListeners();
    try {
      final rows = await _repository.page(
          query: _query,
          filter: _filter,
          after: _visible.last,
          limit: SupplierRepository.pageSize + 1);
      if (_disposed || request != _requestId) return;
      _busy = false;
      _accept(rows, true);
    } catch (error, stack) {
      if (_disposed || request != _requestId) return;
      _fail(error, stack);
    }
    notifyListeners();
  }

  void _change({bool debounce = false}) {
    _debounce?.cancel();
    if (_source != null && !_busy) {
      _apply();
      notifyListeners();
      return;
    }
    _requestId++;
    _busy = true;
    if (debounce) {
      _debounce = Timer(
          const Duration(milliseconds: 180), () => refresh(showLoading: false));
      notifyListeners();
    } else {
      refresh(showLoading: false);
      notifyListeners();
    }
  }

  void onSearchChanged(String value) {
    _query = value.trim().toLowerCase();
    _change(debounce: _query.isNotEmpty);
  }

  void clearSearch() => onSearchChanged('');
  void setFilter(SupplierFilter value) {
    _filter = value;
    _change();
  }

  void _apply() {
    _more = false;
    _error = null;
    _visible = _source!.where((supplier) {
      if (_filter != SupplierFilter.all &&
          supplier.supplierType.label != _filter.label) {
        return false;
      }
      if (_query.isEmpty) return true;
      return supplier.businessName.toLowerCase().contains(_query) ||
          supplier.mobile.contains(_query) ||
          (supplier.contactPersonName?.toLowerCase().contains(_query) ??
              false) ||
          (supplier.gstNumber?.toLowerCase().contains(_query) ?? false);
    }).toList();
    _state =
        _visible.isEmpty ? SupplierListState.empty : SupplierListState.loaded;
  }

  @override
  void dispose() {
    _disposed = true;
    _requestId++;
    _debounce?.cancel();
    _subscription.cancel();
    super.dispose();
  }
}
