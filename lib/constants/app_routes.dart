// =============================================================================
// FILE        : app_routes.dart
// LAYER       : Constants / Navigation
// DESCRIPTION : Single source of truth for route IDs, router paths, page titles,
//               and menu-to-router mapping.
// =============================================================================

class AppRoutes {
  AppRoutes._();

  // Core navigation IDs
  static const String dashboardRoute = '/dashboard';
  static const String settingsRoute = '/settings';
  static const String exitAppRoute = '/exit_app';
  static const String accountProfileRoute = '/account/profile';

  // Settings
  static const String billingSetupRoute = '/settings/billing-setup';
  static const String printTemplatesRoute = '/settings/print-templates';
  static const String metalCostAnalyserRoute = '/settings/metal-cost-analyser';
  static const String backupRestoreRoute = '/settings/backup-restore';
  static const String securityAccessRoute = '/settings/security-access';

  // Customer
  static const String customerListRoute = '/customer/list';
  static const String addCustomerRoute = '/customer/add';
  static const String customerProfileRoute = '/customer/profile';
  static const String defaulterListRoute = '/customer/defaulters';

  // Supplier
  static const String supplierListRoute = '/supplier/list';
  static const String addSupplierRoute = '/supplier/add';

  // Sales
  static const String newSaleRoute = '/sales/pos';
  static const String invoiceCenterRoute = '/sales/invoice-center';
  static const String salesReturnExchangeRoute = '/sales/returns-exchanges';
  static const String bookingAdvanceRoute = '/sales/booking';

  // Purchase
  static const String purchaseEntryRoute = '/purchase/entry';

  // Stock
  static const String inventoryRoute = '/stock/inventory';
  static const String stockSummaryRoute = '/stock/summary';
  static const String stockActivityRoute = '/stock/activity';
  static const String stockSearchRoute = '/stock/search';
  static const String stockValuationRoute = '/stock/valuation';
  static const String addStockRoute = '/stock/add';
  static const String stockTransferRoute = '/stock/transfer';
  static const String lowStockAlertRoute = '/stock/low-alert';

  // Girvi / pawn loan
  static const String newGirviRoute = '/girvi/new';
  static const String girviReleaseRoute = '/girvi/ledger';
  static const String interestCalcRoute = '/girvi/interest';
  static const String noticeAuctionRoute = '/girvi/notice';

  // Finance
  static const String cashBookRoute = '/finance/cashbook';
  static const String cashLedgerRoute = '/finance/cashbook/ledger';
  static const String bankBookRoute = '/finance/bankbook';
  static const String expenseEntryRoute = '/finance/expense';
  static const String dueReportRoute = '/finance/due-report';
  static const String dueCollectionRoute = '/finance/due-collection';
  static const String dueReceiptHistoryRoute = '/finance/due-receipts';

  // Reports
  static const String dayBookRoute = '/reports/daybook';
  static const String salesReportRoute = '/reports/sales';
  static const String purchaseReportRoute = '/reports/purchase';
  static const String gstReportRoute = '/reports/gst';

  static const Map<String, String> _titles = {
    dashboardRoute: 'Dashboard',
    settingsRoute: 'Settings',
    exitAppRoute: 'Exit Application',
    accountProfileRoute: 'My Account',
    billingSetupRoute: 'Billing Setup',
    printTemplatesRoute: 'Print Templates',
    metalCostAnalyserRoute: 'Metal Valuation Desk',
    customerListRoute: 'Customer List',
    addCustomerRoute: 'Add New Customer',
    customerProfileRoute: 'Customer Profile',
    defaulterListRoute: 'Risk & Collections',
    supplierListRoute: 'Supplier List',
    addSupplierRoute: 'Add New Supplier',
    newSaleRoute: 'New Sale (POS)',
    invoiceCenterRoute: 'Invoice Center',
    salesReturnExchangeRoute: 'Return & Reversal Desk',
    bookingAdvanceRoute: 'Booking & Advance',
    purchaseEntryRoute: 'Customer Metal Purchase',
    inventoryRoute: 'Inventory Ledger',
    stockActivityRoute: 'Stock Activity Ledger',
    stockSearchRoute: 'Stock Search Center',
    stockValuationRoute: 'Metal Valuation Desk',
    addStockRoute: 'Add Stock',
    stockTransferRoute: 'Stock Transfer',
    lowStockAlertRoute: 'Low Stock Alerts',
    newGirviRoute: 'New Pledge Ticket',
    girviReleaseRoute: 'Pledge Ledger',
    interestCalcRoute: 'Interest Entry',
    noticeAuctionRoute: 'Contact & Recovery',
    cashBookRoute: 'Account Book',
    cashLedgerRoute: 'Cash Book',
    bankBookRoute: 'Bank Book',
    expenseEntryRoute: 'Expense Book',
    dueReportRoute: 'Due Report',
    dueCollectionRoute: 'Due Collection Entry',
    dueReceiptHistoryRoute: 'Due Receipt History',
    dayBookRoute: 'Day Book',
    salesReportRoute: 'Sales Report',
    purchaseReportRoute: 'Metal Purchase Report',
    stockSummaryRoute: 'Stock Summary',
    gstReportRoute: 'GST Report',
  };

  static String getTitle(String routeId) => _titles[routeId] ?? 'Unknown Page';
}

class RoutePaths {
  RoutePaths._();

  static const String login = '/login';
  static const String authCheck = '/auth-check';
  static const String app = '/app';

  // Core
  static const String dashboard = '/app/dashboard';
  static const String settings = '/app/settings';
  static const String accountProfile = '/app/account/profile';

  // Settings
  static const String billingSetup = '/app/settings/billing-setup';
  static const String printTemplates = '/app/settings/print-templates';
  static const String settingsBackupRestore = '/app/settings/backup-restore';
  static const String settingsMetalCostAnalyser =
      '/app/settings/metal-cost-analyser';

  // Customer
  static const String customerList = '/app/customer/list';
  static const String customerAdd = '/app/customer/add';
  static const String customerProfileBase = '/app/customer/profile';
  static const String customerProfile = '$customerProfileBase/:id';
  static const String customerDefaulters = '/app/customer/defaulters';

  // Supplier
  static const String supplierList = '/app/supplier/list';
  static const String supplierAdd = '/app/supplier/add';
  static const String supplierProfileBase = '/app/supplier/profile';
  static const String supplierProfile = '$supplierProfileBase/:id';

  // Sales
  static const String salesPos = '/app/sales/pos';
  static const String salesInvoiceCenter = '/app/sales/invoice-center';
  static const String salesReturnExchange = '/app/sales/returns-exchanges';
  static const String salesBooking = '/app/sales/booking';
  static const String metalRateMaster = '/app/settings/metal-rates';

  // Purchase
  static const String purchaseEntry = '/app/purchase/entry';

  // Stock
  static const String stockInventory = '/app/stock/inventory';
  static const String stockSummary = '/app/stock/summary';
  static const String stockActivity = '/app/stock/activity';
  static const String stockSearch = '/app/stock/search';
  static const String stockValuation = '/app/stock/valuation';
  static const String stockAdd = '/app/stock/add';
  static const String stockTransfer = '/app/stock/transfer';
  static const String stockLowAlert = '/app/stock/low-alert';

  // Girvi
  static const String girviNew = '/app/girvi/new';
  static const String girviList = '/app/girvi/list';
  static const String girviAccountBase = '/app/girvi/account';
  static const String girviAccountDetail = '$girviAccountBase/:loanId';
  static const String girviInterest = '/app/girvi/interest';
  static const String girviNotice = '/app/girvi/notice';

  // Finance
  static const String financeCashBook = '/app/finance/cashbook';
  static const String financeCashLedger = '/app/finance/cashbook/ledger';
  static const String financeBankLedger = '/app/finance/cashbook/bank-ledger';
  static const String financeBankBook = '/app/finance/bankbook';
  static const String financeExpense = '/app/finance/expense';
  static const String financeDueReport = '/app/finance/due-report';
  static const String financeDueCollection = '/app/finance/due-collection';
  static const String financeDueReceipts = '/app/finance/due-receipts';

  // Reports
  static const String reportDayBook = '/app/reports/daybook';
  static const String reportSales = '/app/reports/sales';
  static const String reportPurchase = '/app/reports/purchase';
  static const String customerMetalCheckoutReport =
      '$reportPurchase/checkout-report';
  static const String customerMetalPurchaseVoucherBase =
      '$reportPurchase/voucher';
  static const String customerMetalPurchaseVoucher =
      '$customerMetalPurchaseVoucherBase/:voucherId';
  static const String reportGst = '/app/reports/gst';

  static String customerProfileFor(int customerId) {
    return '$customerProfileBase/$customerId';
  }

  static String supplierProfileFor(int supplierId) {
    return '$supplierProfileBase/$supplierId';
  }

  static String girviAccountFor(int loanId) {
    return '$girviAccountBase/$loanId';
  }

  static String customerMetalPurchaseVoucherFor(int voucherId) {
    return '$customerMetalPurchaseVoucherBase/$voucherId';
  }
}

class RouteMapper {
  RouteMapper._();

  static const Map<String, String> _pathByRouteId = {
    AppRoutes.dashboardRoute: RoutePaths.dashboard,
    AppRoutes.settingsRoute: RoutePaths.settings,
    AppRoutes.accountProfileRoute: RoutePaths.accountProfile,
    AppRoutes.billingSetupRoute: RoutePaths.billingSetup,
    AppRoutes.printTemplatesRoute: RoutePaths.printTemplates,
    AppRoutes.metalCostAnalyserRoute: RoutePaths.settingsMetalCostAnalyser,
    AppRoutes.backupRestoreRoute: RoutePaths.settingsBackupRestore,
    'backup': RoutePaths.settingsBackupRestore,
    AppRoutes.customerListRoute: RoutePaths.customerList,
    AppRoutes.addCustomerRoute: RoutePaths.customerAdd,
    AppRoutes.defaulterListRoute: RoutePaths.customerDefaulters,
    AppRoutes.supplierListRoute: RoutePaths.supplierList,
    AppRoutes.addSupplierRoute: RoutePaths.supplierAdd,
    AppRoutes.newSaleRoute: RoutePaths.salesPos,
    AppRoutes.invoiceCenterRoute: RoutePaths.salesInvoiceCenter,
    AppRoutes.salesReturnExchangeRoute: RoutePaths.salesReturnExchange,
    AppRoutes.bookingAdvanceRoute: RoutePaths.salesBooking,
    AppRoutes.purchaseEntryRoute: RoutePaths.purchaseEntry,
    AppRoutes.inventoryRoute: RoutePaths.stockInventory,
    AppRoutes.stockSummaryRoute: RoutePaths.stockSummary,
    AppRoutes.stockActivityRoute: RoutePaths.stockActivity,
    AppRoutes.stockSearchRoute: RoutePaths.stockSearch,
    AppRoutes.addStockRoute: RoutePaths.stockAdd,
    AppRoutes.stockTransferRoute: RoutePaths.stockTransfer,
    AppRoutes.lowStockAlertRoute: RoutePaths.stockLowAlert,
    AppRoutes.newGirviRoute: RoutePaths.girviNew,
    AppRoutes.girviReleaseRoute: RoutePaths.girviList,
    AppRoutes.interestCalcRoute: RoutePaths.girviInterest,
    AppRoutes.noticeAuctionRoute: RoutePaths.girviNotice,
    AppRoutes.cashBookRoute: RoutePaths.financeCashBook,
    AppRoutes.cashLedgerRoute: RoutePaths.financeCashLedger,
    AppRoutes.bankBookRoute: RoutePaths.financeBankBook,
    AppRoutes.expenseEntryRoute: RoutePaths.financeExpense,
    AppRoutes.dueReportRoute: RoutePaths.financeDueReport,
    AppRoutes.dueCollectionRoute: RoutePaths.financeDueCollection,
    AppRoutes.dueReceiptHistoryRoute: RoutePaths.financeDueReceipts,
    AppRoutes.dayBookRoute: RoutePaths.reportDayBook,
    AppRoutes.salesReportRoute: RoutePaths.reportSales,
    AppRoutes.purchaseReportRoute: RoutePaths.reportPurchase,
    AppRoutes.gstReportRoute: RoutePaths.reportGst,
  };

  static final Map<String, String> _routeIdByPath = {
    for (final entry in _pathByRouteId.entries) entry.value: entry.key,
    RoutePaths.stockValuation: AppRoutes.metalCostAnalyserRoute,
    RoutePaths.customerProfileBase: AppRoutes.customerListRoute,
    RoutePaths.supplierProfileBase: AppRoutes.supplierListRoute,
  };

  static String toPath(String routeId, {int? entityId}) {
    if (routeId == AppRoutes.customerProfileRoute && entityId != null) {
      return RoutePaths.customerProfileFor(entityId);
    }
    if (routeId == AppRoutes.stockValuationRoute) {
      return RoutePaths.settingsMetalCostAnalyser;
    }
    return _pathByRouteId[routeId] ?? RoutePaths.dashboard;
  }

  static String toRouteId(String location) {
    final parsedPath = Uri.tryParse(location)?.path ?? location;
    final normalizedPath = parsedPath.replaceAll(RegExp(r'/\d+$'), '');
    return _routeIdByPath[normalizedPath] ?? AppRoutes.dashboardRoute;
  }
}
