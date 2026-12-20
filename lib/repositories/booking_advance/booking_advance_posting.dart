part of 'booking_advance_repository.dart';

extension _BookingAdvancePosting on BookingAdvanceRepository {
  Future<int> _runSaveNewBooking({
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

  Future<SavedBookingAdvanceDocument> _runSaveBookingDocument({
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
}
