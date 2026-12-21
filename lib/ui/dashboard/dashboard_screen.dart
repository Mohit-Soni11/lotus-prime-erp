import 'package:lotus_erp/theme/dashboard/dashboard_palette.dart';
import 'package:flutter/material.dart';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'workspace_search.dart';
import '../settings/settings_dashboard/settings_navigation.dart';
import 'dashboard_layout.dart';
import '../../ui/dashboard/top_bar.dart';
import '../../logic/dashboard/dashboard_repository.dart';
import '../../models/dashboard/user_profile.dart';
import '../../constants/app_routes.dart';
import '../../core/events/shop_identity_updates.dart';
import '../../logic/dashboard/dashboard_sources.dart';

import 'date_time_card.dart';
import '../dashboard/bill_card.dart';
import '../dashboard/customer_card.dart';
import '../dashboard/pending_order_card.dart';
import '../../features/dashboard/shop_identity/presentation/shop_identity_card.dart';
import '../dashboard/live_rates_card.dart';
import '../dashboard/quick_actions_card.dart';
import '../dashboard/payment_status_card.dart';
import '../dashboard/daily_counter_card.dart';
import '../dashboard/cash_register_card.dart';
import 'package:lotus_erp/core/logging/app_logger.dart';

class DashboardScreen extends StatefulWidget {
  final DashboardSources? sources;
  final Function(String routeId) onNavigate;
  final ValueChanged<int> onOpenCustomer;
  final void Function(int billId, int? customerId) onOpenInvoice;

  const DashboardScreen({
    super.key,
    this.sources,
    required this.onNavigate,
    required this.onOpenCustomer,
    required this.onOpenInvoice,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final _sources = widget.sources ?? DashboardSources();
  late final DashboardRepository _repository = _sources.dashboard();
  final _ratesKey = GlobalKey(),
      _counterKey = GlobalKey(),
      _cashKey = GlobalKey(),
      _identityKey = GlobalKey(),
      _paymentsKey = GlobalKey();
  UserProfile? _currentUser;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    ShopIdentityUpdates.instance.revision.addListener(_refreshCurrentUser);
    _connectToDatabase();
  }

  Future<void> _connectToDatabase() async {
    try {
      final user = await _repository.fetchUserProfile();
      if (!mounted) return;
      setState(() {
        _currentUser = user;
        _isLoading = false;
      });
    } catch (e) {
      AppLogger.debug('🔴 Error: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _refreshCurrentUser() async {
    final user = await _repository.fetchUserProfile();
    if (!mounted) return;
    setState(() => _currentUser = user);
  }

  @override
  void dispose() {
    ShopIdentityUpdates.instance.revision.removeListener(_refreshCurrentUser);
    _repository.dispose();
    super.dispose();
  }

  bool _searching = false;
  Future<void> _search() async {
    if (_searching || ModalRoute.of(context)?.isCurrent == false) return;
    _searching = true;
    try {
      final result =
          await WorkspaceSearch.open(context, _repository.searchUniversal);
      if (!mounted || result == null) return;
      final id = int.tryParse(result.id);
      switch (result.type) {
        case 'Workspace':
          widget.onNavigate(result.id);
        case 'Setting':
          SettingsNavigation.open(context, result.id, widget.onNavigate);
        case 'Customer':
          if (id != null) widget.onOpenCustomer(id);
        case 'Supplier':
          if (id != null) context.push(RoutePaths.supplierProfileFor(id));
        case 'Invoice':
          context
              .push(Uri(path: RoutePaths.salesInvoiceCenter, queryParameters: {
            'billNo': result.title,
            if (result.invoiceDate != null)
              'month': result.invoiceDate!.toIso8601String()
          }).toString());
        case 'Loan':
          if (id != null) context.push(RoutePaths.girviAccountFor(id));
      }
    } finally {
      _searching = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
          backgroundColor: DashboardPalette.background,
          body: Center(
              child: CircularProgressIndicator(color: DashboardPalette.gold)));
    }
    return CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.keyK, control: true):
              _search,
          const SingleActivator(LogicalKeyboardKey.keyK, meta: true): _search,
        },
        child: Focus(
            autofocus: true,
            child: Scaffold(
                backgroundColor: DashboardPalette.background,
                body: SafeArea(
                  child: Column(children: [
                    TopBar(
                        currentUser: _currentUser ??
                            const UserProfile(
                                name: 'Guest', role: 'Viewer', isOnline: false),
                        repository: _repository,
                        onSearch: _search,
                        onNavChange: (action) => widget.onNavigate(
                            action == 'New Sale'
                                ? AppRoutes.newSaleRoute
                                : action)),
                    Expanded(
                        child: DashboardLayout(
                            metrics: [
                          const DateAndTimeCard(),
                          BillGeneratedCard(
                              createLogic: _sources.bills,
                              onTap: () => widget
                                  .onNavigate(AppRoutes.invoiceCenterRoute)),
                          NewCustomerCard(
                              createLogic: _sources.customers,
                              onTap: () => widget
                                  .onNavigate(AppRoutes.customerListRoute)),
                          PendingOrdersCard(
                              createLogic: _sources.orders,
                              onTap: () => widget
                                  .onNavigate(AppRoutes.bookingAdvanceRoute)),
                        ],
                            rates: LiveRatesCard(
                                key: _ratesKey, ratesStream: _sources.rates),
                            counter: DailyCounterCard(
                                key: _counterKey,
                                createLogic: _sources.counter),
                            identity: ShopIdentityCard(
                                key: _identityKey, reader: _sources.identity),
                            shortcuts:
                                QuickActionsCard(onNavigate: widget.onNavigate),
                            payments: PaymentStatusCard(
                                key: _paymentsKey,
                                repository: _sources.payments,
                                onOpenCustomer: widget.onOpenCustomer,
                                onOpenInvoice: widget.onOpenInvoice),
                            cash: CashRegisterCard(
                                key: _cashKey,
                                createLogic: _sources.cash,
                                onNavigate: widget.onNavigate))),
                  ]),
                ))));
  }
}
