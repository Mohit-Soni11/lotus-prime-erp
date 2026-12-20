import 'package:lotus_erp/core/domain/rupee_precision.dart';
import 'package:lotus_erp/features/finance/transactions/domain/services/receipt_allocation.dart';
// =============================================================================
// FILE        : booking_advance_repository.dart
// MODULE      : Sales / Booking & Advance
// LAYER       : Repository / Database
// DESCRIPTION : All database operations for the Booking & Advance module.
// =============================================================================

import 'package:drift/drift.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/core/logging/app_logger.dart';
import 'package:lotus_erp/features/customer/domain/services/customer_contact_value.dart';
import 'package:lotus_erp/features/sales_pos/domain/services/pos_invoice_series_formatter.dart';
import 'package:lotus_erp/helpers/search/fuzzy_search_helper.dart';
import 'package:lotus_erp/models/setting/billing_setup/booking_advance_billing_model.dart';
import 'package:lotus_erp/models/purchase/purchase_enums/purchase_enums.dart';
import 'package:lotus_erp/models/purchase/purchase_voucher_origin.dart';
import 'package:lotus_erp/repositories/setting/billing_setup/booking_advance_billing_repo.dart';
import 'package:lotus_erp/repositories/setting/shop_setup/shop_session_manager.dart';
import 'package:lotus_erp/repositories/setting/shop_setup/shop_setup_repository.dart';
import 'package:lotus_erp/repositories/purchase/purchase_entry_repository.dart';
import 'booking_advance_financial_posting.dart';

part 'booking_advance_repository_helpers.dart';
part 'booking_advance_posting.dart';
part 'booking_advance_models.dart';

class BookingAdvanceRepository {
  final AppDatabase _db;
  ShopSetupRepository? _shopRepository;
  BookingAdvanceBillingRepo? _billingSettingsRepository;

  BookingAdvanceRepository({
    AppDatabase? db,
    ShopSetupRepository? shopRepository,
    BookingAdvanceBillingRepo? billingSettingsRepository,
  })  : _db = db ?? AppDatabase(),
        _shopRepository = shopRepository,
        _billingSettingsRepository = billingSettingsRepository;

  ShopSetupRepository get _effectiveShopRepository =>
      _shopRepository ??= ShopSetupRepository();

  BookingAdvanceBillingRepo get _effectiveBillingSettingsRepository =>
      _billingSettingsRepository ??= BookingAdvanceBillingRepo(db: _db);

  Future<BookingAdvanceBillingModel> fetchBillingSettings() {
    return _effectiveBillingSettingsRepository.fetch();
  }

  /// Returns the current Indian financial year string.
  /// Example: April 2025 to March 2026 is represented as "2526".
  String getCurrentFinancialYear() {
    final now = DateTime.now();
    final startYear = now.month < 4 ? now.year - 1 : now.year;
    final endYear = startYear + 1;
    return '${(startYear % 100).toString().padLeft(2, '0')}'
        '${(endYear % 100).toString().padLeft(2, '0')}';
  }

  String getCurrentDocumentYearToken([DateTime? date]) {
    return PosInvoiceSeriesFormatter.financialYearToken(date ?? DateTime.now());
  }

  String formatBookingNumber({
    required String shopCode,
    required String yearToken,
    required int sequence,
    String documentPrefix = BookingAdvanceBillingModel.defaultDocumentPrefix,
  }) {
    final normalizedPrefix = documentPrefix
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]'), '');
    return '${PosInvoiceSeriesFormatter.normalizeBusinessCode(shopCode)}-'
        '${normalizedPrefix.isEmpty ? BookingAdvanceBillingModel.defaultDocumentPrefix : normalizedPrefix}-'
        '${PosInvoiceSeriesFormatter.normalizeFinancialYearToken(yearToken)}-'
        '${sequence < 1 ? '0001' : sequence.toString().padLeft(4, '0')}';
  }

  Future<String> resolveShopDocumentCode() async {
    try {
      final tenantId = await ShopSessionManager.getPermanentTenantId();
      final shopData =
          await _effectiveShopRepository.fetchExistingSetup(tenantId);
      final shopName = _shopNameFromSetup(shopData);
      return PosInvoiceSeriesFormatter.businessCode(shopName);
    } catch (error) {
      AppLogger.debug('Booking shop code sync failed: $error');
      return PosInvoiceSeriesFormatter.businessCode('');
    }
  }

  /// Returns the next available sequence for the active financial year.
  Future<int> getNextBookingSequence({
    String? shopCode,
    String? yearToken,
    String documentPrefix = BookingAdvanceBillingModel.defaultDocumentPrefix,
  }) async {
    final normalizedYearToken =
        PosInvoiceSeriesFormatter.normalizeFinancialYearToken(
      yearToken ?? getCurrentDocumentYearToken(),
    );
    final normalizedPrefix = documentPrefix
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[^A-Z0-9]'), '');
    final prefix = normalizedPrefix.isEmpty
        ? BookingAdvanceBillingModel.defaultDocumentPrefix
        : normalizedPrefix;
    final legacyFinancialYear = _legacyFinancialYearSpan(normalizedYearToken);
    final legacyCalendarYear = _legacyCalendarYear(normalizedYearToken);
    final rows = await _db.customSelect(
      '''
      SELECT order_no
      FROM sales_orders
      WHERE order_no LIKE ?
         OR order_no LIKE ?
         OR order_no LIKE ?
      ''',
      variables: [
        Variable.withString('%-$prefix-$normalizedYearToken-%'),
        Variable.withString('$prefix-%-$legacyFinancialYear-%'),
        Variable.withString('$prefix-%-$legacyCalendarYear-%'),
      ],
      readsFrom: {_db.salesOrders},
    ).get();

    var maxSequence = 0;
    for (final row in rows) {
      final sequence = _bookingDocumentSequence(
        row.read<String>('order_no'),
        yearToken: normalizedYearToken,
        documentPrefix: prefix,
      );
      if (sequence > maxSequence) maxSequence = sequence;
    }

    return maxSequence + 1;
  }

  Future<int> resolveCustomerForBooking({
    int? selectedCustomerId,
    required String customerName,
    required String customerMobile,
    required String address,
    required String panNumber,
    required String gstNumber,
  }) async {
    if (selectedCustomerId != null && selectedCustomerId > 0) {
      final existing = await (_db.select(_db.customers)
            ..where((tbl) => tbl.id.equals(selectedCustomerId)))
          .getSingleOrNull();
      if (existing != null) return existing.id;
    }

    final cleanMobile = customerMobile.replaceAll(RegExp(r'[^0-9]'), '');
    if (cleanMobile.isNotEmpty) {
      final existing = await (_db.select(_db.customers)
            ..where((tbl) => tbl.mobile.equals(cleanMobile)))
          .getSingleOrNull();
      if (existing != null) return existing.id;
    }

    final displayName = customerName.trim().isEmpty
        ? cleanMobile.isEmpty
            ? 'Walk-in Customer'
            : 'Customer ${cleanMobile.substring(cleanMobile.length - 4)}'
        : customerName.trim();

    return _db.into(_db.customers).insert(
          CustomersCompanion(
            name: Value(displayName),
            firstName: Value(displayName),
            mobile: Value(CustomerContactValue.storageMobile(cleanMobile)),
            addressLine1: Value(_nullable(address)),
            panNumber: Value(_nullableUpper(panNumber)),
            gstNumber: Value(_nullableUpper(gstNumber)),
            type: const Value('Standard'),
            customerTier: const Value('Standard'),
            notes: cleanMobile.isEmpty
                ? const Value('Created from Booking & Advance quick entry.')
                : const Value.absent(),
          ),
        );
  }

  // ===========================================================================
  // SAVE NEW BOOKING
  // ===========================================================================

  Future<int> saveNewBooking({
    required int customerId,
    required String customerName,
    required String customerMobile,
    required String itemName,
    required String itemDesc,
    required String metalType,
    required String purity,
    required double approxWeight,
    required String bookingType,
    required double lockedRate,
    required DateTime? deliveryDate,
    required String? notes,
    required double totalAdvance,
    required double goldRate,
    required bool isGst,
  }) =>
      _runSaveNewBooking(
          customerId: customerId,
          customerName: customerName,
          customerMobile: customerMobile,
          itemName: itemName,
          itemDesc: itemDesc,
          metalType: metalType,
          purity: purity,
          approxWeight: approxWeight,
          bookingType: bookingType,
          lockedRate: lockedRate,
          deliveryDate: deliveryDate,
          notes: notes,
          totalAdvance: totalAdvance,
          goldRate: goldRate,
          isGst: isGst);

  Future<SavedBookingAdvanceDocument> saveBookingDocument({
    required int customerId,
    required List<BookingAdvanceLineDraft> lines,
    List<BookingAdvanceScrapMetalDraft> scrapLines = const [],
    double? cashReceived,
    double upiReceived = 0,
    double cardReceived = 0,
    int? upiBankAccountId,
    int? cardBankAccountId,
  }) =>
      _runSaveBookingDocument(
          customerId: customerId,
          lines: lines,
          scrapLines: scrapLines,
          cashReceived: cashReceived,
          upiReceived: upiReceived,
          cardReceived: cardReceived,
          upiBankAccountId: upiBankAccountId,
          cardBankAccountId: cardBankAccountId);

  Future<EditableBookingAdvance?> fetchEditableBooking(int orderId) async {
    final order = await (_db.select(_db.salesOrders)
          ..where((tbl) => tbl.id.equals(orderId)))
        .getSingleOrNull();
    if (order == null) return null;

    final customer = await (_db.select(_db.customers)
          ..where((tbl) => tbl.id.equals(order.customerId)))
        .getSingleOrNull();
    final advances = await (_db.select(_db.orderAdvances)
          ..where((tbl) => tbl.orderId.equals(orderId))
          ..orderBy([(tbl) => OrderingTerm.asc(tbl.paymentDate)]))
        .get();
    final posted = await fetchPostedMoney(order.orderNo);

    return EditableBookingAdvance(
      order: order,
      customer: customer,
      advances: advances,
      paymentAmounts: {
        if (posted.cash > 0) 'CASH': posted.cash,
        if (posted.upi > 0) 'UPI': posted.upi,
        if (posted.card > 0) 'CARD': posted.card,
      },
    );
  }

  Future<BookingAdvancePostedMoney> fetchPostedMoney(String orderNo) async {
    final referencePrefix = '$orderNo#ADV#';
    final cash = await _db.customSelect(
      '''SELECT COALESCE(SUM(amount), 0) AS amount FROM cash_transactions
         WHERE is_voided = 0 AND type = 'INCOME' AND category = 'ADVANCE'
           AND payment_mode = 'CASH' AND substr(reference_id, 1, ?) = ?''',
      variables: [
        Variable.withInt(referencePrefix.length),
        Variable.withString(referencePrefix),
      ],
    ).getSingle();
    final bank = await _db.customSelect(
      '''SELECT payment_mode, SUM(amount) AS amount FROM bank_transactions
         WHERE is_voided = 0 AND type = 'CREDIT'
           AND category = 'ADVANCE_RECEIVED'
           AND substr(reference_id, 1, ?) = ?
         GROUP BY payment_mode''',
      variables: [
        Variable.withInt(referencePrefix.length),
        Variable.withString(referencePrefix),
      ],
    ).get();
    final byMode = {
      for (final row in bank)
        row.read<String>('payment_mode'): row.read<double>('amount'),
    };
    return (
      cash: cash.read<double>('amount'),
      upi: byMode['UPI'] ?? 0,
      card: byMode['CARD'] ?? 0,
    );
  }

  Future<List<EditableBookingAdvance>> fetchPrintableBookings(
    List<int> orderIds,
  ) async {
    final printableBookings = <EditableBookingAdvance>[];
    for (final orderId in orderIds) {
      final booking = await fetchEditableBooking(orderId);
      if (booking != null) {
        printableBookings.add(booking);
      }
    }
    return List.unmodifiable(printableBookings);
  }

  Future<String> resolveShopDisplayName() async {
    try {
      final tenantId = await ShopSessionManager.getPermanentTenantId();
      final shopData =
          await _effectiveShopRepository.fetchExistingSetup(tenantId);
      final shopName = _shopNameFromSetup(shopData);
      return shopName.isEmpty ? 'Shop Name Not Set' : shopName;
    } catch (error) {
      AppLogger.debug('Booking shop profile sync failed: $error');
      return 'Shop Name Not Set';
    }
  }

  Future<void> updateBooking({
    required int orderId,
    required int customerId,
    required String itemName,
    required String metalType,
    required String purity,
    required double approxWeight,
    required String bookingType,
    required double lockedRate,
    required DateTime? deliveryDate,
    required String? notes,
    required double totalAdvance,
    required double rateOnDate,
  }) async {
    await _db.transaction(() async {
      final existing = await (_db.select(_db.orderAdvances)
            ..where((row) => row.orderId.equals(orderId)))
          .get();
      final savedCents = existing.fold<int>(
          0, (sum, row) => sum + RupeePrecision.paise(row.amountPaid));
      if (RupeePrecision.paise(totalAdvance) != savedCents) {
        throw StateError(
          'Existing advance receipts cannot be changed through booking edit. Record a separate receipt or reversal.',
        );
      }
      await (_db.update(_db.salesOrders)
            ..where((tbl) => tbl.id.equals(orderId)))
          .write(
        SalesOrdersCompanion(
          customerId: Value(customerId),
          itemName: Value(itemName),
          metalType: Value(metalType),
          purity: Value(purity),
          approxWeight: Value(approxWeight),
          bookingType: Value(bookingType),
          lockedRate: Value(lockedRate),
          deliveryDate: Value(deliveryDate),
          notes: Value(notes),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }

  Future<bool> markConvertedToSale({
    required int orderId,
    required String invoiceNumber,
  }) async {
    // Compatibility check for callers that previously closed the booking after checkout.
    final linked = await (_db.select(_db.bills)
          ..where((b) =>
              b.billNo.equals(invoiceNumber) &
              b.sourceAdvanceOrderId.equals(orderId)))
        .getSingleOrNull();
    if (linked == null) return false;
    return await (_db.select(_db.salesOrders)
              ..where(
                  (o) => o.id.equals(orderId) & o.status.equals('DELIVERED')))
            .getSingleOrNull() !=
        null;
  }

  // ===========================================================================
  // CUSTOMER SEARCH
  // ===========================================================================

  Future<List<Map<String, dynamic>>> searchCustomers(String query) async {
    final term = query.trim();
    if (term.length < 2) return [];

    final rows = await _db.select(_db.customers).get();
    final isNumeric = RegExp(r'^\d+$').hasMatch(term);
    final normalizedTerm = term.toLowerCase();
    final results = isNumeric
        ? rows
            .where((row) => CustomerContactValue.displayMobile(row.mobile)
                .contains(normalizedTerm))
            .take(8)
            .toList(growable: false)
        : FuzzySearchHelper.searchObjects(
            items: rows,
            query: normalizedTerm,
            getSearchText: (row) =>
                '${row.name} ${CustomerContactValue.displayMobile(row.mobile)}',
            maxResults: 8,
            threshold: 0.30,
          );

    return results
        .map((c) => {
              'id': c.id,
              'name': c.name,
              'mobile': CustomerContactValue.displayMobile(c.mobile),
              'address': customerAddressForBooking(c),
              'city': customerAddressForBooking(c),
            })
        .toList();
  }

  String customerAddressForBooking(Customer row) {
    final parts = <String>[
      row.addressLine1 ?? '',
      row.addressLine2 ?? '',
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
}
