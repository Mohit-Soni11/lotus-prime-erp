// =============================================================================
// FILE        : supplier_repository.dart
// MODULE      : Supplier
// LAYER       : Repository
// DESCRIPTION : All DB read/write operations for Suppliers.
//               Single source of truth for supplier data access.
// =============================================================================

import 'dart:convert';

import 'package:drift/drift.dart' as drift;

import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/supplier/supplier_model.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/supplier/supplier_enums.dart';

class SupplierRepository {
  final AppDatabase _db;
  SupplierRepository(this._db);

  // ── READ ────────────────────────────────────────────────────────────────

  static const pageSize = 40;

  Future<int> activeCount() async {
    final table = _db.suppliers;
    final count = table.id.count();
    final row = await (_db.selectOnly(table)
          ..addColumns([count])
          ..where(table.status.equals(SupplierStatus.active.label)))
        .getSingle();
    return row.read(count) ?? 0;
  }

  /// The last business name and id form a stable cursor even for duplicate names.
  Future<List<SupplierListItemModel>> page({
    String query = '',
    SupplierFilter filter = SupplierFilter.all,
    SupplierListItemModel? after,
    int limit = pageSize,
  }) async {
    if (limit == 0) return const [];
    final term = query.trim().toLowerCase();
    final rows = await _db.customSelect('''
      SELECT id,business_name,contact_person_name,mobile,gst_number,supplier_type,status,created_at
      FROM suppliers WHERE status=?
      ${filter == SupplierFilter.all ? '' : 'AND supplier_type=?'}
      ${after == null ? '' : 'AND (business_name,id) > (?,?)'}
      ${term.isEmpty ? '' : """
        AND (instr(lower(business_name),?)>0 OR instr(mobile,?)>0
          OR instr(lower(contact_person_name),?)>0 OR instr(lower(gst_number),?)>0)
      """}
      ORDER BY business_name,id LIMIT ?
    ''', variables: [
      drift.Variable.withString(SupplierStatus.active.label),
      if (filter != SupplierFilter.all) drift.Variable.withString(filter.label),
      if (after != null) ...[
        drift.Variable.withString(after.businessName),
        drift.Variable.withInt(after.id)
      ],
      if (term.isNotEmpty)
        for (var i = 0; i < 4; i++) drift.Variable.withString(term),
      drift.Variable.withInt(limit),
    ], readsFrom: {
      _db.suppliers
    }).get();
    return [
      for (final row in rows)
        SupplierListItemModel(
            id: row.read<int>('id'),
            businessName: row.read<String>('business_name'),
            contactPersonName: row.readNullable<String>('contact_person_name'),
            mobile: row.read<String>('mobile'),
            gstNumber: row.readNullable<String>('gst_number'),
            supplierType:
                SupplierType.fromLabel(row.read<String>('supplier_type')),
            status: SupplierStatus.fromLabel(row.read<String>('status')),
            createdAt: row.read<DateTime>('created_at'))
    ];
  }

  /// All active suppliers ordered by business name
  Future<List<SupplierListItemModel>> getAllSuppliers() => page(limit: -1);

  Future<List<SupplierListItemModel>> searchSuppliers(String query) =>
      page(query: query, limit: -1);

  Future<List<SupplierListItemModel>> getByType(SupplierType type) =>
      page(filter: SupplierFilter.values.byName(type.name), limit: -1);

  /// Full supplier record for profile / edit
  Future<SupplierModel?> getById(int id) async {
    final row = await (_db.select(
      _db.suppliers,
    )..where((s) => s.id.equals(id)))
        .getSingleOrNull();
    return row != null ? _toModel(row) : null;
  }

  Future<SupplierLedgerSnapshot> getLedgerSnapshot(int supplierId) async {
    final supplier = await getById(supplierId);
    final rows = await _db.customSelect(
      '''
      SELECT
        id,
        voucher_no,
        supplier_invoice_no,
        tax_type,
        party_name,
        gross_amount,
        grand_total,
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
        payment_status,
        stock_entry_count,
        created_at
      FROM purchase_vouchers
      WHERE supplier_id = ?
      ORDER BY created_at DESC
      ''',
      variables: [drift.Variable<int>(supplierId)],
      readsFrom: {_db.suppliers},
    ).get();

    final history = rows.map(_toPurchaseHistoryItem).toList(growable: false);
    final openingBalance = supplier?.openingBalance ?? 0.0;
    final voucherDue = history.fold<double>(
      0.0,
      (sum, item) => sum + item.balanceDue,
    );
    final oldDueAdjusted = history.fold<double>(
      0.0,
      (sum, item) => sum + item.oldDueAdjustedAmount,
    );
    final outstanding = (openingBalance + voucherDue - oldDueAdjusted).clamp(
      0.0,
      double.infinity,
    );

    return SupplierLedgerSnapshot(
      supplierId: supplierId,
      supplierName: supplier?.businessName ?? '',
      openingBalance: openingBalance,
      voucherDueTotal: voucherDue,
      oldDueAdjustedTotal: oldDueAdjusted,
      outstandingDue: outstanding.toDouble(),
      history: history,
    );
  }

  // ── WRITE ───────────────────────────────────────────────────────────────

  Future<int> addSupplier(SupplierModel m) async {
    return _db.into(_db.suppliers).insert(_toCompanion(m));
  }

  Future<bool> updateSupplier(SupplierModel m) async {
    if (m.id == null) return false;
    final n = await (_db.update(
      _db.suppliers,
    )..where((s) => s.id.equals(m.id!)))
        .write(_toCompanionUpdate(m));
    return n > 0;
  }

  /// Soft delete — mark Inactive
  Future<bool> isMobileDuplicate(
    String mobile, {
    int? excludeSupplierId,
  }) async {
    final normalized = mobile.trim();
    if (normalized.isEmpty) return false;

    final table = _db.suppliers;
    final query = _db.selectOnly(table)
      ..addColumns([table.id])
      ..where(table.mobile.equals(normalized))
      ..limit(1);
    if (excludeSupplierId != null) {
      query.where(table.id.equals(excludeSupplierId).not());
    }
    return await query.getSingleOrNull() != null;
  }

  Future<bool> deactivateSupplier(int id) async {
    final n = await (_db.update(_db.suppliers)..where((s) => s.id.equals(id)))
        .write(const SuppliersCompanion(status: drift.Value('Inactive')));
    return n > 0;
  }

  // ── HELPERS ─────────────────────────────────────────────────────────────

  SupplierModel _toModel(Supplier row) => SupplierModel(
        id: row.id,
        businessName: row.businessName,
        contactPersonName: row.contactPersonName,
        supplierType: SupplierType.fromLabel(row.supplierType),
        mobile: row.mobile,
        whatsapp: row.whatsapp,
        email: row.email,
        alternateContact: row.alternateContact,
        panNumber: row.panNumber,
        gstNumber: row.gstNumber,
        addressLine1: row.addressLine1,
        addressLine2: row.addressLine2,
        state: row.state,
        pincode: row.pincode,
        country: row.country,
        openingBalance: row.openingBalance,
        notes: row.notes,
        status: SupplierStatus.fromLabel(row.status),
        createdAt: row.createdAt,
      );

  SupplierPurchaseHistoryItem _toPurchaseHistoryItem(drift.QueryRow row) {
    final meta = _decodeMeta(row.readNullable<String>('payment_meta'));
    final balanceDue = _resolvePurchaseBalanceDue(row, meta);
    final metalFineDue = _resolveMetalFineDue(row, meta);
    final metalFineCredit = _resolveMetalFineCredit(row, meta);
    return SupplierPurchaseHistoryItem(
      voucherId: row.read<int>('id'),
      voucherNo: row.read<String>('voucher_no'),
      supplierInvoiceNo: row.readNullable<String>('supplier_invoice_no'),
      taxType: row.readNullable<String>('tax_type') ?? 'NORMAL',
      purchaseCategory: (meta['purchaseCategory'] as String?) ??
          _categoryFromTaxType(
            row.readNullable<String>('tax_type'),
          ),
      inputCreditStatus: (meta['inputCreditStatus'] as String?) ??
          _creditStatusFromTaxType(row.readNullable<String>('tax_type')),
      partyName: row.read<String>('party_name'),
      grossAmount: row.read<double>('gross_amount'),
      grandTotal: row.read<double>('grand_total'),
      totalPaid: row.read<double>('total_paid'),
      balanceDue: balanceDue,
      ratePerKg: row.read<double>('rate_per_kg'),
      metalPaidGrossWeight: row.read<double>('metal_paid_gross_weight'),
      metalPaidPurity: row.read<double>('metal_paid_purity'),
      metalPaidFine: row.read<double>('metal_paid_fine'),
      metalPaidValue: row.read<double>('metal_paid_value'),
      metalFineDue: metalFineDue,
      metalFineDueValue: _resolveMetalFineDueValue(meta, metalFineDue),
      metalFineCredit: metalFineCredit,
      metalFineCreditValue: _resolveMetalFineCreditValue(meta, metalFineCredit),
      dueMode: row.readNullable<String>('due_mode'),
      excessMode: row.readNullable<String>('excess_mode'),
      promiseDate: _dateFromMillis(row.readNullable<int>('promise_date')),
      paymentStatus: row.read<String>('payment_status'),
      stockEntryCount: row.read<int>('stock_entry_count'),
      createdAt: _dateFromMillis(row.read<int>('created_at')) ?? DateTime.now(),
      billPhotoPath: (meta['supplierBillAttachmentPath'] as String?) ??
          meta['billPhotoPath'] as String?,
      oldDueBefore: _readDouble(meta['oldDueBefore']),
      oldDueAdjustedAmount: _readDouble(meta['oldDueAdjustedAmount']),
      metalLineCount: (meta['metalLines'] as List?)?.length ?? 0,
    );
  }

  double _resolvePurchaseBalanceDue(
    drift.QueryRow row,
    Map<String, dynamic> meta,
  ) {
    final storedDue = row.read<double>('balance_due');
    if (storedDue > 0.005) {
      return storedDue;
    }

    final settlementPreference =
        (meta['settlementPreference'] as String?)?.trim() ??
            row.readNullable<String>('due_mode')?.trim();
    final savedDue = _readDouble(meta['dueAmount']);
    if (savedDue > 0.005 && settlementPreference != 'metal') {
      return savedDue;
    }

    final cashTarget = _readDouble(meta['cashTargetAmount']);
    final cashPaid = _readDouble(meta['cashBankPaidTotal']);
    final cashDue = (cashTarget - cashPaid).clamp(0.0, double.infinity);

    return cashDue.clamp(0.0, double.infinity).toDouble();
  }

  double _resolveMetalFineDue(
    drift.QueryRow row,
    Map<String, dynamic> meta,
  ) {
    final settlementPreference =
        (meta['settlementPreference'] as String?)?.trim() ??
            row.readNullable<String>('due_mode')?.trim();
    if (settlementPreference != 'metal') {
      return 0.0;
    }

    final savedFineDue = _readDouble(meta['fineDueWeight']);
    if (savedFineDue > 0.005) {
      return savedFineDue;
    }

    return _readDouble(meta['metalFineShortage']);
  }

  double _resolveMetalFineDueValue(
    Map<String, dynamic> meta,
    double metalFineDue,
  ) {
    final savedValue = _readDouble(meta['fineDueValue']);
    if (savedValue > 0.005) {
      return savedValue;
    }

    final shortageValue = _readDouble(meta['metalFineShortageValue']);
    if (shortageValue > 0.005) {
      return shortageValue;
    }

    return metalFineDue * _readDouble(meta['ratePerGram']);
  }

  double _resolveMetalFineCredit(
    drift.QueryRow row,
    Map<String, dynamic> meta,
  ) {
    final settlementPreference =
        (meta['settlementPreference'] as String?)?.trim() ??
            row.readNullable<String>('excess_mode')?.trim();
    if (settlementPreference != 'credit') {
      return 0.0;
    }

    final savedCredit = _readDouble(meta['supplierCreditFineWeight']);
    if (savedCredit > 0.005) {
      return savedCredit;
    }

    return _readDouble(meta['metalFineExcess']);
  }

  double _resolveMetalFineCreditValue(
    Map<String, dynamic> meta,
    double metalFineCredit,
  ) {
    final savedValue = _readDouble(meta['supplierCreditValue']);
    if (savedValue > 0.005) {
      return savedValue;
    }

    final excessValue = _readDouble(meta['metalFineExcessValue']);
    if (excessValue > 0.005) {
      return excessValue;
    }

    return metalFineCredit * _readDouble(meta['ratePerGram']);
  }

  Map<String, dynamic> _decodeMeta(String? raw) {
    if (raw == null || raw.trim().isEmpty) {
      return const {};
    }
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : const {};
    } catch (_) {
      return const {};
    }
  }

  double _readDouble(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value) ?? 0.0;
    }
    return 0.0;
  }

  String _categoryFromTaxType(String? taxType) {
    return taxType?.trim().toUpperCase() == 'GST'
        ? 'GST_PURCHASE'
        : 'NON_GST_PURCHASE';
  }

  String _creditStatusFromTaxType(String? taxType) {
    return taxType?.trim().toUpperCase() == 'GST' ? 'ITC_ELIGIBLE' : 'NO_ITC';
  }

  DateTime? _dateFromMillis(int? millis) {
    if (millis == null || millis <= 0) {
      return null;
    }
    return DateTime.fromMillisecondsSinceEpoch(millis);
  }

  SuppliersCompanion _toCompanion(SupplierModel m) => SuppliersCompanion.insert(
        businessName: m.businessName.trim(),
        contactPersonName: drift.Value(m.contactPersonName?.trim()),
        supplierType: drift.Value(m.supplierType.label),
        mobile: m.mobile.trim(),
        whatsapp: drift.Value(m.whatsapp?.trim()),
        email: drift.Value(m.email?.trim()),
        alternateContact: drift.Value(m.alternateContact?.trim()),
        panNumber: drift.Value(m.panNumber?.trim().toUpperCase()),
        gstNumber: drift.Value(m.gstNumber?.trim().toUpperCase()),
        addressLine1: drift.Value(m.addressLine1?.trim()),
        addressLine2: drift.Value(m.addressLine2?.trim()),
        state: drift.Value(m.state?.trim()),
        pincode: drift.Value(m.pincode?.trim()),
        country: drift.Value(m.country),
        openingBalance: drift.Value(m.openingBalance),
        notes: drift.Value(m.notes?.trim()),
        status: drift.Value(m.status.label),
      );

  SuppliersCompanion _toCompanionUpdate(SupplierModel m) => SuppliersCompanion(
        businessName: drift.Value(m.businessName.trim()),
        contactPersonName: drift.Value(m.contactPersonName?.trim()),
        supplierType: drift.Value(m.supplierType.label),
        mobile: drift.Value(m.mobile.trim()),
        whatsapp: drift.Value(m.whatsapp?.trim()),
        email: drift.Value(m.email?.trim()),
        alternateContact: drift.Value(m.alternateContact?.trim()),
        panNumber: drift.Value(m.panNumber?.trim().toUpperCase()),
        gstNumber: drift.Value(m.gstNumber?.trim().toUpperCase()),
        addressLine1: drift.Value(m.addressLine1?.trim()),
        addressLine2: drift.Value(m.addressLine2?.trim()),
        state: drift.Value(m.state?.trim()),
        pincode: drift.Value(m.pincode?.trim()),
        country: drift.Value(m.country),
        openingBalance: drift.Value(m.openingBalance),
        notes: drift.Value(m.notes?.trim()),
        status: drift.Value(m.status.label),
        updatedAt: drift.Value(DateTime.now()),
      );
}

class SupplierLedgerSnapshot {
  final int supplierId;
  final String supplierName;
  final double openingBalance;
  final double voucherDueTotal;
  final double oldDueAdjustedTotal;
  final double outstandingDue;
  final List<SupplierPurchaseHistoryItem> history;

  const SupplierLedgerSnapshot({
    required this.supplierId,
    required this.supplierName,
    required this.openingBalance,
    required this.voucherDueTotal,
    required this.oldDueAdjustedTotal,
    required this.outstandingDue,
    required this.history,
  });

  bool get hasOutstandingDue => outstandingDue > 0.005;
}

class SupplierPurchaseHistoryItem {
  final int voucherId;
  final String voucherNo;
  final String? supplierInvoiceNo;
  final String taxType;
  final String purchaseCategory;
  final String inputCreditStatus;
  final String partyName;
  final double grossAmount;
  final double grandTotal;
  final double totalPaid;
  final double balanceDue;
  final double ratePerKg;
  final double metalPaidGrossWeight;
  final double metalPaidPurity;
  final double metalPaidFine;
  final double metalPaidValue;
  final double metalFineDue;
  final double metalFineDueValue;
  final double metalFineCredit;
  final double metalFineCreditValue;
  final String? dueMode;
  final String? excessMode;
  final DateTime? promiseDate;
  final String paymentStatus;
  final int stockEntryCount;
  final DateTime createdAt;
  final String? billPhotoPath;
  final double oldDueBefore;
  final double oldDueAdjustedAmount;
  final int metalLineCount;

  const SupplierPurchaseHistoryItem({
    required this.voucherId,
    required this.voucherNo,
    this.supplierInvoiceNo,
    required this.taxType,
    required this.purchaseCategory,
    required this.inputCreditStatus,
    required this.partyName,
    required this.grossAmount,
    required this.grandTotal,
    required this.totalPaid,
    required this.balanceDue,
    required this.ratePerKg,
    required this.metalPaidGrossWeight,
    required this.metalPaidPurity,
    required this.metalPaidFine,
    required this.metalPaidValue,
    this.metalFineDue = 0.0,
    this.metalFineDueValue = 0.0,
    this.metalFineCredit = 0.0,
    this.metalFineCreditValue = 0.0,
    this.dueMode,
    this.excessMode,
    this.promiseDate,
    required this.paymentStatus,
    required this.stockEntryCount,
    required this.createdAt,
    this.billPhotoPath,
    this.oldDueBefore = 0.0,
    this.oldDueAdjustedAmount = 0.0,
    this.metalLineCount = 0,
  });

  bool get hasBillPhoto => billPhotoPath != null && billPhotoPath!.isNotEmpty;
  bool get isGstPurchase =>
      purchaseCategory.trim().toUpperCase() == 'GST_PURCHASE' ||
      taxType.trim().toUpperCase() == 'GST';
  bool get isInputCreditEligible =>
      inputCreditStatus.trim().toUpperCase() == 'ITC_ELIGIBLE';
}
