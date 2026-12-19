// -----------------------------------------------------------------------------
// FILE: customer_list_logic.dart
// MODULE: Customer -> Customer List
// DESCRIPTION: Controller for search, filter, sort, refresh, and UI state.
// -----------------------------------------------------------------------------

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../models/customer/customer_enums/customer_list_enums.dart';
import '../../models/customer/customer_list/customer_list_ui_model.dart';
import '../../repositories/customer/customer_list_repository.dart';
import 'package:lotus_erp/core/logging/app_logger.dart';

class CustomerListLogic extends ChangeNotifier {
  final CustomerListRepository _repo;

  CustomerListLogic({CustomerListRepository? repo})
      : _repo = repo ?? CustomerListRepository() {
    _changesSubscription = _repo.watchChanges().listen(
      (_) {
        _changeDebounce?.cancel();
        _changeDebounce = Timer(const Duration(milliseconds: 150), () {
          if (!_isDisposed) refresh(showLoading: false);
        });
      },
      onError: (Object error, StackTrace stackTrace) {
        AppLogger.error(
          'Customer change watcher failed.',
          error: error,
          stackTrace: stackTrace,
        );
      },
    );
    refresh();
  }

  CustomerListState _state = CustomerListState.loading;
  List<CustomerListItemModel> _filteredList = [];
  CustomerListStatsModel _stats = CustomerListStatsModel.loading();
  CustomerFilter _activeFilter = CustomerFilter.all;
  CustomerSort _activeSort = CustomerSort.newest;
  String _searchQuery = "";
  String? _errorMessage;
  Timer? _searchDebounce;
  Timer? _changeDebounce;
  late final StreamSubscription<void> _changesSubscription;
  CustomerDirectory? _directory;
  bool _more = false;
  bool _busy = false;
  bool get hasMore => _more;
  bool get busy => _busy;
  int _requestId = 0;
  bool _isDisposed = false;

  CustomerListState get state => _state;
  List<CustomerListItemModel> get customers => _filteredList;
  CustomerListStatsModel get stats => _stats;
  CustomerFilter get activeFilter => _activeFilter;
  CustomerSort get activeSort => _activeSort;
  String get searchQuery => _searchQuery;
  String? get errorMessage => _errorMessage;

  bool get isLoading => _state == CustomerListState.loading;
  bool get isEmpty => _state == CustomerListState.empty;
  bool get isSearching => _searchQuery.isNotEmpty;
  int get totalLoadedCount =>
      _directory?.localRows?.length ?? _filteredList.length;

  void onSearchChanged(String query) {
    _searchQuery = query.trim();
    _searchDebounce?.cancel();
    _requestId++;
    _busy = true;
    _searchDebounce = Timer(const Duration(milliseconds: 180), _showSelection);
  }

  void clearSearch() {
    _searchQuery = '';
    _showSelection();
  }

  void setFilter(CustomerFilter filter) {
    if (filter == _activeFilter && _searchQuery.isEmpty) return;
    _activeFilter = filter;
    _searchQuery = '';
    _showSelection();
  }

  void setSort(CustomerSort sort) {
    if (sort == _activeSort) return;
    _activeSort = sort;
    _showSelection();
  }

  void _showSelection() {
    if (_isDisposed) return;
    _searchDebounce?.cancel();
    if (_directory == null || _state == CustomerListState.error) {
      refresh();
    } else if (_directory!.localRows != null) {
      _busy = false;
      _rebuildVisibleCustomers(_directory!.localRows!);
      notifyListeners();
    } else {
      _load(refreshData: false);
    }
  }

  Future<void> loadMore() async {
    if (!_busy && _more) await _load(refreshData: false, append: true);
  }

  Future<void> refresh({bool showLoading = true}) =>
      _load(refreshData: true, showLoading: showLoading);

  Future<void> _load(
      {required bool refreshData,
      bool append = false,
      bool showLoading = false}) async {
    if (_isDisposed) return;
    _searchDebounce?.cancel();
    final request = ++_requestId;
    _busy = true;
    if (showLoading || _state == CustomerListState.error) {
      _state = CustomerListState.loading;
    }
    if (refreshData) _directory = null;
    notifyListeners();
    try {
      final directory = refreshData ? await _repo.openDirectory() : _directory!;
      if (_isDisposed || request != _requestId) return;
      final local = directory.localRows;
      if (local != null) {
        _more = false;
        _rebuildVisibleCustomers(local);
      } else {
        final result = await directory.page(
            filter: _activeFilter,
            sort: _activeSort,
            query: _searchQuery,
            offset: append ? _filteredList.length : 0);
        if (_isDisposed || request != _requestId) return;
        _more = result.more;
        _filteredList = [if (append) ..._filteredList, ...result.items];
        _state = _filteredList.isEmpty
            ? CustomerListState.empty
            : CustomerListState.loaded;
      }
      _stats = directory.stats;
      _directory = directory;
      _errorMessage = null;
    } catch (error, stackTrace) {
      if (_isDisposed || request != _requestId) return;
      AppLogger.error('Customer list refresh failed.',
          error: error, stackTrace: stackTrace);
      if (showLoading) _stats = CustomerListStatsModel.empty();
      _errorMessage = 'Failed to refresh customers. Please try again.';
      if (!append) _state = CustomerListState.error;
    }
    _busy = false;
    notifyListeners();
  }

  void _rebuildVisibleCustomers(List<CustomerListItemModel> rows) {
    _filteredList = CustomerDirectory.selectLocal(rows,
        filter: _activeFilter, sort: _activeSort, query: _searchQuery);
    _state = _filteredList.isEmpty
        ? CustomerListState.empty
        : CustomerListState.loaded;
  }

  @override
  void dispose() {
    _isDisposed = true;
    _requestId++;
    _searchDebounce?.cancel();
    _changeDebounce?.cancel();
    _changesSubscription.cancel();
    super.dispose();
  }
}
