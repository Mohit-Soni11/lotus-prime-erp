// =============================================================================
// FILE        : new_girvi_controller.dart
// MODULE      : Girvi / Pawn
// LAYER       : Logic / Controller
// DESCRIPTION : ChangeNotifier controller for the New Girvi screen.
//               Handles: customer selection, item entry, weight calculation,
//               loan amount, ticket generation,
//               form validation, and DB save.
// =============================================================================

import 'package:drift/drift.dart' as drift;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:lotus_erp/database/db/app_database.dart';
import '../../models/girvi/girvi_enums.dart';
import '../../models/girvi/girvi_persistence_models.dart';
import '../../models/setting/billing_setup/girvi_billing_model.dart';
import '../../repositories/girvi/girvi_details_repository.dart';
import '../../repositories/girvi/girvi_repository.dart';
import '../../repositories/setting/billing_setup/girvi_billing_repo.dart';
import 'package:lotus_erp/core/logging/app_logger.dart';
part 'new_girvi_save.dart';

class NewGirviController extends ChangeNotifier {
  void _publishChange() => notifyListeners();

  final AppDatabase _db;
  final GirviRepository _repo;
  final GirviDetailsRepository _detailsRepo;
  final GirviBillingRepo _billingRepo;

  NewGirviController(
    AppDatabase db, {
    GirviBillingRepo? billingRepo,
  })  : _db = db,
        _repo = GirviRepository(db),
        _detailsRepo = GirviDetailsRepository(db),
        _billingRepo = billingRepo ?? GirviBillingRepo(db: db);

  // ── TICKET ────────────────────────────────────────────────────────────────
  String _ticketNo = '';
  String get ticketNo => _ticketNo;

  // ── CUSTOMER ──────────────────────────────────────────────────────────────
  Customer? _selectedCustomer;
  Customer? get selectedCustomer => _selectedCustomer;
  bool get hasCustomer => _selectedCustomer != null;

  void selectCustomer(Customer customer) {
    _selectedCustomer = customer;
    notifyListeners();
  }

  void clearCustomer() {
    _selectedCustomer = null;
    notifyListeners();
  }

  // ── ITEM DETAILS ──────────────────────────────────────────────────────────
  int _itemCount = 1;
  int get itemCount => _itemCount;

  void setItemCount(int count) {
    _itemCount = count.clamp(1, 99);
    notifyListeners();
  }

  MetalType _metalType = MetalType.gold;
  MetalType get metalType => _metalType;

  void setMetalType(MetalType v) {
    _metalType = v;
    // Reset purity to relevant default
    if (v == MetalType.gold) {
      _metalPurity = MetalPurity.k22;
    } else if (v == MetalType.silver) {
      _metalPurity = MetalPurity.s925;
    } else {
      _metalPurity = MetalPurity.k22;
    }
    notifyListeners();
  }

  MetalPurity _metalPurity = MetalPurity.k22;
  MetalPurity get metalPurity => _metalPurity;

  void setMetalPurity(MetalPurity v) {
    _metalPurity = v;
    notifyListeners();
  }

  // ── WEIGHT ────────────────────────────────────────────────────────────────
  double _grossWeight = 0.0;
  double _stoneWeight = 0.0;
  double get grossWeight => _grossWeight;
  double get stoneWeight => _stoneWeight;

  double get netWeight =>
      (_grossWeight - _stoneWeight).clamp(0.0, double.infinity);

  void onGrossWeightChanged(String v) {
    _grossWeight = double.tryParse(v) ?? 0.0;
    notifyListeners();
  }

  void onStoneWeightChanged(String v) {
    _stoneWeight = double.tryParse(v) ?? 0.0;
    notifyListeners();
  }

  void syncStructuredItems({
    required int itemCount,
    required double grossWeight,
    required double stoneWeight,
    MetalType? metalType,
    MetalPurity? metalPurity,
  }) {
    _itemCount = itemCount.clamp(1, 99);
    _grossWeight = grossWeight;
    _stoneWeight = stoneWeight;
    if (metalType != null) _metalType = metalType;
    if (metalPurity != null) _metalPurity = metalPurity;
    notifyListeners();
  }

  void clearStructuredItems() {
    _grossWeight = 0.0;
    _stoneWeight = 0.0;
    _itemCount = 1;
    _loanAmount = 0.0;
    notifyListeners();
  }

  // ── LOAN AMOUNT ───────────────────────────────────────────────────────────
  double _loanAmount = 0.0;
  double get loanAmount => _loanAmount;

  void onLoanAmountChanged(String v) {
    _loanAmount = double.tryParse(v) ?? 0.0;
    notifyListeners();
  }

  // ── INTEREST RATE ─────────────────────────────────────────────────────────
  double _interestRate = 0.0;
  int _durationMonths = 0;

  double get interestRate => _interestRate;
  int get durationMonths => _durationMonths;

  void onInterestRateChanged(String v) {
    final value = v.trim();
    _interestRate = value.isEmpty ? 0.0 : (double.tryParse(value) ?? 0.0);
    notifyListeners();
  }

  void onDurationChanged(String v) {
    final value = v.trim();
    _durationMonths = value.isEmpty ? 0 : (int.tryParse(value) ?? 0);
    notifyListeners();
  }

  // ── DISBURSEMENT MODE ─────────────────────────────────────────────────────
  GirviPaymentMode _disbursementMode = GirviPaymentMode.cash;
  GirviPaymentMode get disbursementMode => _disbursementMode;

  void setDisbursementMode(GirviPaymentMode v) {
    _disbursementMode = v;
    notifyListeners();
  }

  // ── START DATE ────────────────────────────────────────────────────────────
  DateTime _startDate = DateTime.now();
  DateTime get startDate => _startDate;

  /// Computed maturity date
  DateTime get maturityDate {
    int month = _startDate.month + _durationMonths;
    int year = _startDate.year;
    while (month > 12) {
      month -= 12;
      year++;
    }
    final day = _startDate.day;
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, day.clamp(1, lastDay));
  }

  void setStartDate(DateTime d) {
    _startDate = d;
    notifyListeners();
  }

  // ── KYC ───────────────────────────────────────────────────────────────────
  GirviIdProofType? _idProofType;
  GirviIdProofType? get idProofType => _idProofType;

  void setIdProofType(GirviIdProofType? v) {
    _idProofType = v;
    notifyListeners();
  }

  // ── STATUS ────────────────────────────────────────────────────────────────
  bool _isSaving = false;
  bool _isLoadingEdit = false;
  bool _isEditMode = false;
  int? _editingLoanId;
  int? _lastSavedLoanId;
  GirviLoanDetails? _editingDetails;
  String? _errorMessage;
  String? _successMessage;
  bool _initialized = false;

  bool get isSaving => _isSaving;
  bool get isLoadingEdit => _isLoadingEdit;
  bool get isEditMode => _isEditMode;
  int? get editingLoanId => _editingLoanId;
  int? get lastSavedLoanId => _lastSavedLoanId;
  GirviLoanDetails? get editingDetails => _editingDetails;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  bool get isFormReady => hasCustomer && _loanAmount > 0 && netWeight > 0;
  GirviBillingModel _billingSettings = GirviBillingModel.defaults;
  GirviBillingModel get billingSettings => _billingSettings;

  // ── INIT ──────────────────────────────────────────────────────────────────

  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;
    try {
      _billingSettings = await _billingRepo.fetch();
      _ticketNo = await _repo.generateNextTicketNo(
        prefix: _billingSettings.girviPrefix,
        startingNumber: _billingSettings.startingNumber,
      );
    } catch (e) {
      _billingSettings = GirviBillingModel.defaults;
      _ticketNo = 'GRV-----';
      AppLogger.debug('NewGirviController.initialize error: $e');
    }
    notifyListeners();
  }

  Future<bool> initializeForEdit(int loanId) async {
    if (_initialized && _editingLoanId == loanId && _editingDetails != null) {
      return true;
    }

    _initialized = true;
    _isLoadingEdit = true;
    _isEditMode = true;
    _editingLoanId = loanId;
    _lastSavedLoanId = loanId;
    _errorMessage = null;
    _successMessage = null;
    notifyListeners();

    try {
      _billingSettings = await _billingRepo.fetch();
      final details = await _detailsRepo.getLoanDetails(loanId);
      if (details == null) {
        _errorMessage = 'Selected Girvi ticket could not be found.';
        _isLoadingEdit = false;
        notifyListeners();
        return false;
      }
      if (details.loan.invoiceGenerated ||
          details.loan.status != 'ACTIVE' ||
          details.disbursements.isNotEmpty) {
        _errorMessage = 'Funded Girvi tickets cannot be edited.';
        _isLoadingEdit = false;
        notifyListeners();
        return false;
      }

      final customer = await (_db.select(_db.customers)
            ..where((row) => row.id.equals(details.loan.customerId)))
          .getSingleOrNull();
      if (customer == null) {
        _errorMessage =
            'Customer details for this Girvi ticket could not be loaded.';
        _isLoadingEdit = false;
        notifyListeners();
        return false;
      }

      final loan = details.loan;
      _editingDetails = details;
      _selectedCustomer = customer;
      _ticketNo = loan.ticketNo;
      _itemCount = loan.itemCount.clamp(1, 99);
      _metalType = MetalType.fromDb(loan.metalType);
      _metalPurity = MetalPurity.fromDb(loan.metalPurity);
      _grossWeight = loan.grossWeight;
      _stoneWeight = loan.stoneWeight;
      _loanAmount = loan.loanAmount;
      _interestRate = loan.interestRate;
      _durationMonths = loan.durationMonths;
      _startDate = loan.startDate;
      _idProofType = loan.idProofType == null
          ? null
          : GirviIdProofType.fromDb(loan.idProofType!);
      if (details.disbursements.isNotEmpty) {
        _disbursementMode =
            GirviPaymentMode.fromDb(details.disbursements.first.mode);
      } else {
        _disbursementMode = GirviPaymentMode.fromDb(loan.disbursementMode);
      }

      _isLoadingEdit = false;
      notifyListeners();
      return true;
    } catch (e) {
      AppLogger.debug('NewGirviController.initializeForEdit error: $e');
      _errorMessage = 'Girvi ticket could not be loaded for editing.';
      _isLoadingEdit = false;
      notifyListeners();
      return false;
    }
  }

  // ── VALIDATION ────────────────────────────────────────────────────────────

  String? validateItemDescription(String? v) {
    if (v == null || v.trim().isEmpty) {
      return 'Item description is required';
    }
    if (v.trim().length < 3) {
      return 'Description too short';
    }
    return null;
  }

  String? validateGrossWeight(String? v) {
    if (v == null || v.isEmpty) return 'Enter gross weight';
    final d = double.tryParse(v);
    if (d == null || d <= 0) return 'Enter valid weight (> 0)';
    return null;
  }

  String? validateLoanAmount(String? v) {
    if (v == null || v.isEmpty) return 'Enter loan amount';
    final d = double.tryParse(v);
    if (d == null || d <= 0) return 'Amount must be > 0';
    return null;
  }

  String? validateInterestRate(String? v) {
    if (v == null || v.isEmpty) return 'Enter interest rate';
    final d = double.tryParse(v);
    if (d == null || d < 0) return 'Rate must be at least 0';
    if (d > 30) return 'Rate seems too high (max 30%)';
    return null;
  }

  String? validateDuration(String? v) {
    if (v == null || v.isEmpty) return 'Enter duration';
    final i = int.tryParse(v);
    if (i == null || i < 1) return 'Duration must be at least 1 month';
    if (i > 120) return 'Max 120 months (10 years)';
    return null;
  }

  // ── SAVE ──────────────────────────────────────────────────────────────────

  Future<bool> saveLoan({
    required List<GirviLoanItemInput> items,
    required List<GirviDisbursementInput> disbursements,
    required bool invoiceGenerated,
    required String? idProofNumber,
    required String? idProofImagePath,
    required String? notes,
  }) =>
      _runSaveLoan(
          items: items,
          disbursements: disbursements,
          invoiceGenerated: invoiceGenerated,
          idProofNumber: idProofNumber,
          idProofImagePath: idProofImagePath,
          notes: notes);

  // ── RESET ─────────────────────────────────────────────────────────────────

  Future<void> resetForm() async {
    _selectedCustomer = null;
    _itemCount = 1;
    _metalType = MetalType.gold;
    _metalPurity = MetalPurity.k22;
    _grossWeight = 0.0;
    _stoneWeight = 0.0;
    _loanAmount = 0.0;
    _editingLoanId = null;
    _lastSavedLoanId = null;
    _editingDetails = null;
    _isEditMode = false;
    _isLoadingEdit = false;
    _interestRate = 0.0;
    _durationMonths = 0;
    _disbursementMode = GirviPaymentMode.cash;
    _startDate = DateTime.now();
    _idProofType = null;
    _errorMessage = null;
    _successMessage = null;
    _initialized = false;
    await initialize(); // regenerates ticket number
  }

  static String _formatStoredNumber(double value) {
    if (!value.isFinite) return '0';
    if ((value - value.roundToDouble()).abs() < 0.000001) {
      return value.toStringAsFixed(0);
    }
    return value.toStringAsFixed(3);
  }
}
