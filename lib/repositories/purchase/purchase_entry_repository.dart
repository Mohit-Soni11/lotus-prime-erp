import 'package:drift/drift.dart' as drift;

import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/finance/transactions/data/finance_transaction_numbering.dart';
import '../../models/finance/bank_book/bank_book_enums.dart';
import '../../models/finance/cash_book/cash_book_enums.dart';
import '../../models/purchase/purchase_enums/purchase_enums.dart';
import '../../models/purchase/purchase_voucher_origin.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/stock_item/stock_enums.dart';
import 'package:lotus_erp/features/sales_pos/domain/services/pos_invoice_series_formatter.dart';
import 'package:lotus_erp/core/logging/app_logger.dart';
part 'entry/voucher_sequence.dart';
part 'entry/schema_compatibility.dart';
part 'entry/posting_checks.dart';
part 'entry/stock_intake.dart';
part 'entry/stock_lots.dart';
part 'entry/payment_posting.dart';
part 'entry/purchase_labels.dart';
part 'entry/purchase_models.dart';

enum PurchaseStockTrackingMode { unit, lot }

class PurchaseEntryRepository {
  final AppDatabase _db;
  late final FinanceTransactionNumbering _numbering;
  String? _lastErrorMessage;

  PurchaseEntryRepository({AppDatabase? db}) : _db = db ?? AppDatabase() {
    _numbering = FinanceTransactionNumbering(_db);
  }

  String? get lastErrorMessage => _lastErrorMessage;

  Future<int> getNextSequence(
          {String? voucherPrefix,
          String documentCode = "PUR",
          String? yearToken}) =>
      _nextVoucherSequence(
          voucherPrefix: voucherPrefix,
          documentCode: documentCode,
          yearToken: yearToken);
  Future<PurchaseSaveResult?> savePurchase(PurchaseVoucherDraft draft) async {
    _lastErrorMessage = null;
    try {
      await _ensurePurchaseSchemaCompatibility();
      return await _db.transaction(() async {
        _assertDraftCanBePosted(draft);
        await _assertVoucherNoAvailable(draft.voucherNo);
        await _assertHuidsAvailable(_draftHuids(draft));

        final now = DateTime.now();
        final createdAtMs = now.millisecondsSinceEpoch;
        final isSupplierPurchase = draft.source == PurchaseSource.fromSupplier;
        final stockStatus = isSupplierPurchase
            ? StockStatus.available.label
            : StockStatus.processing.label;
        final entryOrigin = draft.entryOrigin ??
            (isSupplierPurchase
                ? PurchaseVoucherOrigin.supplierPurchase
                : PurchaseVoucherOrigin.customerMetalPurchase);
        final paymentStatus = entryOrigin == PurchaseVoucherOrigin.addStock
            ? 'NOT_TRACKED'
            : _resolvePaymentStatus(
                draft.balanceDue,
                draft.totalPaid,
                draft.dueMode,
              );

        await _db.customStatement(
          '''
          INSERT INTO purchase_vouchers (
            voucher_no,
            sequence_no,
            supplier_invoice_no,
            source_type,
            customer_id,
            supplier_id,
            party_name,
            contact_name,
            mobile,
            city,
            pan_number,
            gst_number,
            tax_type,
            discount_type,
            discount_value,
            discount_amount,
            gross_amount,
            taxable_amount,
            gst_amount,
            cgst_amount,
            sgst_amount,
            grand_total,
            cash_paid,
            upi_paid,
            bank_paid,
            card_paid,
            total_paid,
            balance_due,
            rate_per_kg,
            metal_paid_gross_weight,
            metal_paid_purity,
            metal_paid_fine,
            metal_paid_value,
            due_mode,
            excess_mode,
            promise_date,
            payment_meta,
            seller_photo_path,
            payment_status,
            stock_entry_count,
            status,
            created_at,
            updated_at
          ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
          ''',
          [
            draft.voucherNo,
            draft.sequenceNo,
            draft.supplierInvoiceNo,
            draft.source == PurchaseSource.fromCustomer
                ? 'CUSTOMER'
                : 'SUPPLIER',
            draft.party.customerId,
            draft.party.supplierId,
            draft.party.name,
            draft.party.contactName,
            draft.party.mobile,
            draft.party.city,
            draft.party.panNumber,
            draft.party.gstNumber,
            draft.taxType == PurchaseTaxType.gst ? 'GST' : 'NORMAL',
            draft.discountType == PurchaseDiscountType.percentage
                ? 'PERCENTAGE'
                : 'FLAT',
            draft.discountValue,
            draft.discountAmount,
            draft.grossAmount,
            draft.taxableAmount,
            draft.gstAmount,
            draft.cgstAmount,
            draft.sgstAmount,
            draft.grandTotal,
            draft.cashPaid,
            draft.upiPaid,
            draft.bankPaid,
            draft.cardPaid,
            draft.totalPaid,
            draft.balanceDue,
            draft.ratePerKg,
            draft.metalPaidGrossWeight,
            draft.metalPaidPurity,
            draft.metalPaidFine,
            draft.metalPaidValue,
            draft.dueMode,
            draft.excessMode,
            draft.promiseDate?.millisecondsSinceEpoch,
            draft.paymentMeta,
            draft.sellerPhotoPath?.trim().isEmpty ?? true
                ? null
                : draft.sellerPhotoPath!.trim(),
            paymentStatus,
            draft.items.length,
            'SAVED',
            createdAtMs,
            createdAtMs,
          ],
        );

        final voucherRow = await _db
            .customSelect('SELECT last_insert_rowid() AS id')
            .getSingle();
        final voucherId = voucherRow.read<int>('id');
        await _db.customStatement(
          'UPDATE purchase_vouchers SET entry_origin = ? WHERE id = ?',
          [entryOrigin.storageValue, voucherId],
        );

        var stockEntryCount = 0;
        for (var index = 0; index < draft.items.length; index++) {
          final item = draft.items[index];
          final sku = _buildSku(item.metal, createdAtMs, index + 1);

          await _db.customStatement(
            '''
            INSERT INTO purchase_voucher_items (
              purchase_voucher_id,
              line_no,
              sku,
              metal_type,
              item_description,
              item_company,
              item_segment,
              gross_weight,
              less_weight,
              net_weight,
              purity,
              fine_weight,
              wastage_percent,
              wastage_fine_weight,
              valuation_fine_weight,
              rate,
              making_total,
              quantity,
              quantity_mode,
              packet_count,
              pieces_per_packet,
              line_amount,
              created_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            ''',
            [
              voucherId,
              index + 1,
              sku,
              item.metal.displayName,
              item.description,
              item.companyLabel.trim(),
              item.segmentLabel.trim(),
              item.grossWeight,
              item.lessWeight,
              item.netWeight,
              item.purity,
              item.fineWeight,
              item.wastagePercent,
              item.wastageFineWeight,
              item.valuationFineWeight > 0
                  ? item.valuationFineWeight
                  : item.fineWeight + item.wastageFineWeight,
              item.rate,
              item.makingTotal,
              item.quantity,
              item.quantityMode,
              item.packetCount,
              item.piecesPerPacket,
              item.lineAmount,
              createdAtMs,
            ],
          );
          final purchaseVoucherItemId = await _lastInsertRowId();

          final stockItemId = await _db.into(_db.stockItems).insert(
                StockItemsCompanion(
                  sku: drift.Value(sku),
                  itemName: drift.Value(
                    item.description.isNotEmpty
                        ? item.description
                        : '${item.subCategory} Purchase Item',
                  ),
                  description: drift.Value(
                    _buildStockDescription(
                      voucherNo: draft.voucherNo,
                      partyName: draft.party.name,
                      companyLabel: item.companyLabel,
                      segmentLabel: item.segmentLabel,
                      purityLabel: item.purityLabel.isEmpty
                          ? _purityLabel(item)
                          : item.purityLabel,
                      labourCharge: item.labourCharge,
                      labourType: item.labourType,
                    ),
                  ),
                  category: drift.Value(_categoryLabel(item.metal)),
                  subCategory: drift.Value(
                    item.subCategory.isEmpty
                        ? 'Purchase Inward'
                        : item.subCategory,
                  ),
                  metalType: drift.Value(item.metal.displayName),
                  purity: drift.Value(
                    item.purityLabel.isEmpty
                        ? _purityLabel(item)
                        : item.purityLabel,
                  ),
                  grossWeight: drift.Value(item.grossWeight),
                  stoneWeight: drift.Value(item.lessWeight),
                  netWeight: drift.Value(item.netWeight),
                  wastage: drift.Value(item.wastagePercent),
                  purchaseRate: drift.Value(
                    item.effectiveRatePerGram > 0
                        ? item.effectiveRatePerGram
                        : item.rate,
                  ),
                  makingCharge: drift.Value(item.labourCharge),
                  makingChargeType: drift.Value(item.labourType.label),
                  purchasePrice: drift.Value(
                    item.lineAmount / (item.quantity > 0 ? item.quantity : 1),
                  ),
                  mrp: drift.Value(
                    item.lineAmount / (item.quantity > 0 ? item.quantity : 1),
                  ),
                  huid: drift.Value(_primaryHuid(item)),
                  hsnCode: drift.Value(
                    item.hsnCode?.trim().isEmpty ?? true ? null : item.hsnCode,
                  ),
                  supplierId: drift.Value(
                    isSupplierPurchase ? draft.party.supplierId : null,
                  ),
                  supplierName: drift.Value(
                    isSupplierPurchase ? draft.party.name : null,
                  ),
                  quantity: drift.Value(item.quantity > 0 ? item.quantity : 1),
                  status: drift.Value(stockStatus),
                  gstRate: drift.Value(item.gstRate),
                ),
              );
          await _db.customUpdate(
            '''
            UPDATE stock_items
            SET company_name = ?,
                quantity_mode = ?,
                packet_count = ?,
                pieces_per_packet = ?
            WHERE id = ?
            ''',
            variables: [
              drift.Variable.withString(item.companyLabel.trim()),
              drift.Variable.withString(item.quantityMode),
              drift.Variable.withInt(item.packetCount),
              drift.Variable.withInt(item.piecesPerPacket),
              drift.Variable.withInt(stockItemId),
            ],
          );
          await _insertPurchaseItemHuids(
            voucherId: voucherId,
            purchaseVoucherItemId: purchaseVoucherItemId,
            stockItemId: stockItemId,
            lineNo: index + 1,
            item: item,
            createdAtMs: createdAtMs,
          );
          await _insertStockItemUnits(
            voucherId: voucherId,
            voucherNo: draft.voucherNo,
            purchaseVoucherItemId: purchaseVoucherItemId,
            stockItemId: stockItemId,
            lineNo: index + 1,
            sku: sku,
            item: item,
            supplierId: isSupplierPurchase ? draft.party.supplierId : null,
            supplierName: isSupplierPurchase ? draft.party.name : null,
            stockStatus: stockStatus,
            createdAtMs: createdAtMs,
          );
          final stockQuantity = item.quantity > 0 ? item.quantity : 1;
          final movementWeightMultiplier = item.weightsAreLineTotals ||
                  item.stockTrackingMode == PurchaseStockTrackingMode.lot
              ? 1
              : stockQuantity;
          await _insertStockMovement(
            stockItemId: stockItemId,
            movementType: isSupplierPurchase ? 'IN' : 'CUSTOMER_METAL_IN',
            sourceType: 'PURCHASE',
            sourceId: voucherId.toString(),
            sourceLineNo: index + 1,
            sourceNumber: draft.voucherNo,
            skuSnapshot: sku,
            metalTypeSnapshot: item.metal.displayName,
            itemNameSnapshot: item.description.isNotEmpty
                ? item.description
                : '${item.subCategory} Purchase Item',
            quantityDelta: stockQuantity,
            grossWeightDelta: item.grossWeight * movementWeightMultiplier,
            netWeightDelta: item.netWeight * movementWeightMultiplier,
            fineWeightDelta: item.fineWeight * movementWeightMultiplier,
            reason: 'Purchase stock inward',
            occurredAt: now,
          );
          stockEntryCount++;
        }

        if (draft.cashPaid > 0) {
          await _insertCashExpense(
            amount: draft.cashPaid,
            paymentMode: PaymentMode.cash,
            voucherNo: draft.voucherNo,
            partyName: draft.party.name,
            txnDate: now,
          );
        }

        if (draft.bankPaid > 0) {
          await _insertBankExpense(
            accountId: await _requireActiveBankAccount(draft.bankAccountId),
            amount: draft.bankPaid,
            paymentMode: BankPaymentMode.neft,
            voucherNo: draft.voucherNo,
            partyName: draft.party.name,
            txnDate: now,
          );
        }

        if (draft.upiPaid > 0) {
          await _insertBankExpense(
            accountId: await _requireActiveBankAccount(draft.upiBankAccountId),
            amount: draft.upiPaid,
            paymentMode: BankPaymentMode.upi,
            voucherNo: draft.voucherNo,
            partyName: draft.party.name,
            txnDate: now,
          );
        }

        if (draft.cardPaid > 0) {
          await _insertBankExpense(
            accountId: await _requireActiveBankAccount(draft.cardBankAccountId),
            amount: draft.cardPaid,
            paymentMode: BankPaymentMode.card,
            voucherNo: draft.voucherNo,
            partyName: draft.party.name,
            txnDate: now,
          );
        }

        await _db.customStatement(
          'UPDATE purchase_vouchers SET stock_entry_count = ?, updated_at = ? WHERE id = ?',
          [stockEntryCount, createdAtMs, voucherId],
        );

        final verification = await _verifyPurchasePosting(
          voucherId: voucherId,
          draft: draft,
          stockEntryCount: stockEntryCount,
        );

        return PurchaseSaveResult(
          voucherId: voucherId,
          voucherNo: draft.voucherNo,
          stockEntryCount: stockEntryCount,
          stockUnitCount: verification.stockUnitCount,
          huidCount: verification.huidCount,
        );
      });
    } catch (error) {
      _lastErrorMessage = _formatSaveError(error);
      AppLogger.debug('PurchaseEntryRepository.savePurchase: $error');
      return null;
    }
  }
}

const String _createStockItemUnitsTableSql = '''
CREATE TABLE IF NOT EXISTS "stock_item_units" (
  "id" INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
  "stock_item_id" INTEGER NOT NULL,
  "purchase_voucher_id" INTEGER,
  "purchase_voucher_item_id" INTEGER,
  "batch_code" TEXT,
  "unit_code" TEXT NOT NULL UNIQUE,
  "piece_no" INTEGER NOT NULL,
  "metal_type" TEXT NOT NULL,
  "item_type" TEXT,
  "company_name" TEXT,
  "segment" TEXT,
  "item_name" TEXT NOT NULL,
  "huid" TEXT,
  "gross_weight" REAL NOT NULL DEFAULT 0.0,
  "less_weight" REAL NOT NULL DEFAULT 0.0,
  "net_weight" REAL NOT NULL DEFAULT 0.0,
  "purity_percent" REAL NOT NULL DEFAULT 0.0,
  "actual_fine_weight" REAL NOT NULL DEFAULT 0.0,
  "wastage_percent" REAL NOT NULL DEFAULT 0.0,
  "wastage_fine_weight" REAL NOT NULL DEFAULT 0.0,
  "valuation_fine_weight" REAL NOT NULL DEFAULT 0.0,
  "rate_per_gram" REAL NOT NULL DEFAULT 0.0,
  "making_amount" REAL NOT NULL DEFAULT 0.0,
  "unit_cost" REAL NOT NULL DEFAULT 0.0,
  "supplier_id" INTEGER,
  "supplier_name" TEXT,
  "status" TEXT NOT NULL DEFAULT 'Available',
  "created_at" INTEGER NOT NULL,
  "updated_at" INTEGER,
  "sold_at" INTEGER,
  FOREIGN KEY ("stock_item_id") REFERENCES "stock_items" ("id") ON DELETE CASCADE,
  FOREIGN KEY ("purchase_voucher_id") REFERENCES "purchase_vouchers" ("id") ON DELETE SET NULL,
  FOREIGN KEY ("purchase_voucher_item_id") REFERENCES "purchase_voucher_items" ("id") ON DELETE SET NULL
)
''';

const List<String> _stockItemUnitsIndexSql = [
  'CREATE INDEX IF NOT EXISTS "idx_stock_item_units_stock_item" ON "stock_item_units" ("stock_item_id")',
  'CREATE INDEX IF NOT EXISTS "idx_stock_item_units_huid" ON "stock_item_units" ("huid")',
  'CREATE INDEX IF NOT EXISTS "idx_stock_item_units_status" ON "stock_item_units" ("status")',
  'CREATE INDEX IF NOT EXISTS "idx_stock_item_units_item_name" ON "stock_item_units" ("item_name")',
  'CREATE INDEX IF NOT EXISTS "idx_stock_item_units_net_weight" ON "stock_item_units" ("net_weight")',
  'CREATE INDEX IF NOT EXISTS "idx_stock_item_units_batch" ON "stock_item_units" ("batch_code")',
];
