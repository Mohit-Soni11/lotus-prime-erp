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

class EditableBookingAdvance {
  const EditableBookingAdvance({
    required this.order,
    required this.customer,
    required this.advances,
    this.paymentAmounts = const {},
  });

  final SalesOrder order;
  final Customer? customer;
  final List<OrderAdvance> advances;
  final Map<String, double> paymentAmounts;
}

class BookingAdvanceLineDraft {
  const BookingAdvanceLineDraft({
    required this.itemName,
    required this.metalType,
    required this.purity,
    required this.approxWeight,
    required this.bookingType,
    required this.lockedRate,
    required this.deliveryDate,
    required this.notes,
    required this.advanceAmount,
    required this.rateOnDate,
  });

  final String itemName;
  final String metalType;
  final String purity;
  final double approxWeight;
  final String bookingType;
  final double lockedRate;
  final DateTime? deliveryDate;
  final String? notes;
  final double advanceAmount;
  final double rateOnDate;
}

class BookingAdvanceScrapMetalDraft {
  const BookingAdvanceScrapMetalDraft({
    required this.itemName,
    required this.metalType,
    required this.grossWeight,
    required this.lessWeight,
    required this.netWeight,
    required this.purity,
    required this.fineWeight,
    required this.rate,
    required this.amount,
  });

  final String itemName;
  final String metalType;
  final double grossWeight;
  final double lessWeight;
  final double netWeight;
  final double purity;
  final double fineWeight;
  final double rate;
  final double amount;
}

class SavedBookingAdvanceDocument {
  const SavedBookingAdvanceDocument({
    required this.bookingNo,
    required this.orderIds,
  });

  final String bookingNo;
  final List<int> orderIds;
}

typedef BookingAdvancePostedMoney = ({double cash, double upi, double card});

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
  }) async {
    final document = await saveBookingDocument(
      customerId: customerId,
      lines: [
        BookingAdvanceLineDraft(
          itemName: itemName,
          metalType: metalType,
          purity: purity,
          approxWeight: approxWeight,
          bookingType: bookingType,
          lockedRate: lockedRate,
          deliveryDate: deliveryDate,
          notes: notes,
          advanceAmount: totalAdvance,
          rateOnDate: goldRate,
        ),
      ],
    );
    return document.orderIds.single;
  }

  Future<SavedBookingAdvanceDocument> saveBookingDocument({
    required int customerId,
    required List<BookingAdvanceLineDraft> lines,
    List<BookingAdvanceScrapMetalDraft> scrapLines = const [],
    double? cashReceived,
    double upiReceived = 0,
    double cardReceived = 0,
    int? upiBankAccountId,
    int? cardBankAccountId,
  }) async {
    if (lines.isEmpty) {
      throw ArgumentError.value(lines, 'lines', 'No booking lines to save.');
    }
    final lineCents = [
      for (final line in lines) RupeePrecision.paise(line.advanceAmount)
    ];
    final totalCents = lineCents.fold<int>(0, (sum, n) => sum + n);
    final metalCents = scrapLines.fold<int>(
        0, (sum, line) => sum + RupeePrecision.paise(line.amount));
    if (lines.any((line) => line.advanceAmount < 0) ||
        scrapLines.any((line) =>
            line.amount < 0 || (line.amount > 0 && line.netWeight <= 0.005))) {
      throw StateError('Invalid booking advance or metal credit.');
    }
    final cashCents =
        RupeePrecision.paise(cashReceived ?? (totalCents - metalCents) / 100);
    final upiCents = RupeePrecision.paise(upiReceived);
    final cardCents = RupeePrecision.paise(cardReceived);
    if (totalCents < 0 ||
        metalCents < 0 ||
        cashCents < 0 ||
        upiCents < 0 ||
        cardCents < 0 ||
        cashCents + upiCents + cardCents + metalCents != totalCents) {
      throw StateError(
          'Advance payment modes and metal credit must equal the saved advance.');
    }

    final shopCode = await resolveShopDocumentCode();
    final yearToken = getCurrentDocumentYearToken();
    final settings = await fetchBillingSettings();

    return _db.transaction(() async {
      final customer = await (_db.select(_db.customers)
            ..where((row) => row.id.equals(customerId)))
          .getSingleOrNull();
      if (customer == null) throw StateError('Booking customer was not found.');
      final remaining = List.of(lineCents);
      List<int> take(int amount) {
        final amounts = allocateReceipt(amount, remaining);
        for (var i = 0; i < remaining.length; i++) {
          remaining[i] -= amounts[i];
        }
        return amounts;
      }

      final cashParts = take(cashCents);
      final upiParts = take(upiCents);
      final cardParts = take(cardCents);
      if (remaining.any((n) => n < 0) ||
          remaining.fold<int>(0, (a, b) => a + b) != metalCents) {
        throw StateError('Booking payments do not reconcile.');
      }
      final posting = BookingAdvanceFinancialPosting(_db);
      final firstSequence = await getNextBookingSequence(
        shopCode: shopCode,
        yearToken: yearToken,
        documentPrefix: settings.documentPrefix,
      );
      final orderIds = <int>[];
      final orderNos = <String>[];

      for (var index = 0; index < lines.length; index++) {
        final line = lines[index];
        final orderNo = formatBookingNumber(
          shopCode: shopCode,
          yearToken: yearToken,
          sequence: firstSequence + index,
          documentPrefix: settings.documentPrefix,
        );
        final orderId = await _db.into(_db.salesOrders).insert(
              SalesOrdersCompanion.insert(
                orderNo: orderNo,
                customerId: customerId,
                itemName: line.itemName,
                metalType: Value(line.metalType),
                purity: Value(line.purity),
                approxWeight: Value(line.approxWeight),
                bookingType: Value(line.bookingType),
                lockedRate: Value(line.lockedRate),
                status: const Value('PENDING'),
                deliveryDate: Value(line.deliveryDate),
                notes: Value(line.notes),
              ),
            );

        if (lineCents[index] > 0) {
          final paymentDate = DateTime.now();
          final receiptId = await _db.into(_db.orderAdvances).insert(
                OrderAdvancesCompanion.insert(
                  orderId: orderId,
                  amountPaid: Value(lineCents[index] / 100),
                  rateOnDate: Value(line.rateOnDate),
                  paymentDate: Value(paymentDate),
                ),
              );
          await _db.customStatement('''
            INSERT INTO booking_receipt_splits
              (receipt_id, booking_no, cash_paise, upi_paise, card_paise, metal_paise)
            VALUES (?, ?, ?, ?, ?, ?)
          ''', [
            receiptId,
            orderNos.isEmpty ? orderNo : orderNos.first,
            cashParts[index],
            upiParts[index],
            cardParts[index],
            remaining[index]
          ]);
          await posting.post(
            receiptId: receiptId,
            orderNo: orderNo,
            customerName: customer.name,
            date: paymentDate,
            cash: cashParts[index] / 100,
            upi: upiParts[index] / 100,
            card: cardParts[index] / 100,
            upiBankAccountId: upiBankAccountId,
            cardBankAccountId: cardBankAccountId,
          );
        }

        orderIds.add(orderId);
        orderNos.add(orderNo);
      }

      final bookingNo = orderNos.length == 1
          ? orderNos.single
          : '${orderNos.first} +${orderNos.length - 1}';
      if (scrapLines.isNotEmpty) {
        await _postBookingScrapMetalPurchase(
          customerId: customerId,
          bookingNo: orderNos.first,
          scrapLines: scrapLines,
          shopCode: shopCode,
          yearToken: yearToken,
        );
      }
      AppLogger.debug(
        'Booking saved: $bookingNo | Lines: ${orderIds.length}',
      );
      return SavedBookingAdvanceDocument(
        bookingNo: bookingNo,
        orderIds: List<int>.unmodifiable(orderIds),
      );
    });
  }

  Future<void> _postBookingScrapMetalPurchase({
    required int customerId,
    required String bookingNo,
    required List<BookingAdvanceScrapMetalDraft> scrapLines,
    required String shopCode,
    required String yearToken,
  }) async {
    final validLines = scrapLines
        .where((line) => line.netWeight > 0.005 && line.amount > 0.005)
        .toList(growable: false);
    if (validLines.isEmpty) return;

    final customer = await (_db.select(_db.customers)
          ..where((table) => table.id.equals(customerId)))
        .getSingleOrNull();
    final total = validLines.fold<int>(
            0, (sum, line) => sum + RupeePrecision.paise(line.amount)) /
        100;
    final purchaseRepository = PurchaseEntryRepository(db: _db);
    final sequence = await purchaseRepository.getNextSequence(
      voucherPrefix: shopCode,
      documentCode: 'BKM',
      yearToken: yearToken,
    );
    final voucherNo =
        '$shopCode-BKM-$yearToken-${sequence.toString().padLeft(4, '0')}';

    final result = await purchaseRepository.savePurchase(
      PurchaseVoucherDraft(
        sequenceNo: sequence,
        voucherNo: voucherNo,
        supplierInvoiceNo: bookingNo,
        source: PurchaseSource.fromCustomer,
        entryOrigin: PurchaseVoucherOrigin.bookingAdvanceMetal,
        taxType: PurchaseTaxType.normal,
        discountType: PurchaseDiscountType.flatAmount,
        discountValue: 0,
        discountAmount: 0,
        grossAmount: total,
        taxableAmount: total,
        gstAmount: 0,
        cgstAmount: 0,
        sgstAmount: 0,
        grandTotal: total,
        cashPaid: 0,
        upiPaid: 0,
        bankPaid: 0,
        cardPaid: 0,
        totalPaid: total,
        balanceDue: 0,
        paymentMeta: 'BOOKING_ADVANCE_METAL|$bookingNo',
        party: PurchaseVoucherPartyDraft(
          customerId: customerId,
          name: customer?.name ?? 'Walk-in Customer',
          mobile: customer?.mobile,
          city: customer == null ? null : customerAddressForBooking(customer),
          panNumber: customer?.panNumber,
          gstNumber: customer?.gstNumber,
        ),
        items: [
          for (final line in validLines)
            PurchaseVoucherItemDraft(
              metal: _purchaseMetalTypeFor(line.metalType),
              description: line.itemName.trim().isEmpty
                  ? '${line.metalType} Booking Advance Metal'
                  : line.itemName.trim(),
              grossWeight: line.grossWeight,
              lessWeight: line.lessWeight,
              netWeight: line.netWeight,
              purity: line.purity,
              fineWeight: line.fineWeight,
              rate: line.rate,
              lineAmount: RupeePrecision.round(line.amount),
              subCategory: 'Booking Advance Metal',
            ),
        ],
      ),
    );

    if (result == null) {
      throw StateError(
        purchaseRepository.lastErrorMessage ??
            'Booking scrap metal purchase could not be posted.',
      );
    }
  }

  PurchaseMetalType _purchaseMetalTypeFor(String value) {
    final normalized = value.trim().toUpperCase();
    if (normalized.contains('SILVER')) return PurchaseMetalType.silver;
    if (normalized.contains('PLATINUM')) return PurchaseMetalType.platinum;
    if (normalized.contains('DIAMOND')) return PurchaseMetalType.diamond;
    return PurchaseMetalType.gold;
  }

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
