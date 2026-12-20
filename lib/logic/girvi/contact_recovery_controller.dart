import 'package:flutter/foundation.dart';
import 'package:lotus_erp/features/authentication/application/auth_service.dart';
import 'package:drift/drift.dart' as drift;

import 'package:lotus_erp/core/logging/app_logger.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import '../../models/girvi/girvi_enums.dart';
import '../../models/girvi/girvi_customer_response_model.dart';
import '../../models/girvi/girvi_loan_model.dart';
import '../../models/girvi/girvi_notice_action_model.dart';
import '../../models/girvi/contact_recovery_model.dart';
import '../../models/finance/bank_book/bank_account_model.dart';
import '../../models/girvi/recovery_pledged_item_detail.dart';
import '../../models/girvi/girvi_recovery_disposition.dart';
import '../../repositories/girvi/girvi_notice_action_repository.dart';
import '../../repositories/girvi/girvi_customer_response_repository.dart';
import '../../repositories/girvi/girvi_notice_document_repository.dart';
import '../../repositories/girvi/girvi_repository.dart';
import '../../repositories/girvi/girvi_interest_period_snapshot_repository.dart';
import '../../repositories/setting/billing_setup/girvi_billing_repo.dart';
import 'girvi_notice_eligibility.dart';
import 'recovery_completion_note.dart';
part 'contact_recovery_notice_actions.dart';
part 'contact_recovery_recovery.dart';

class ContactRecoveryController extends ChangeNotifier {
  void _publishChange() => notifyListeners();

  ContactRecoveryController({
    required String ticketNo,
    AppDatabase? db,
    GirviRepository? repository,
    GirviBillingRepo? billingRepo,
    GirviNoticeActionRepository? noticeActionRepository,
    GirviCustomerResponseRepository? customerResponseRepository,
    GirviNoticeDocumentRepository? noticeDocumentRepository,
  }) : _ticketNo = ticketNo.trim() {
    final resolvedDb = db ?? AppDatabase();
    _db = resolvedDb;
    _repository = repository ?? GirviRepository(resolvedDb);
    _billingRepo = billingRepo ?? GirviBillingRepo(db: resolvedDb);
    _noticeActionRepository =
        noticeActionRepository ?? GirviNoticeActionRepository(resolvedDb);
    _customerResponseRepository = customerResponseRepository ??
        GirviCustomerResponseRepository(resolvedDb);
    _noticeDocumentRepository =
        noticeDocumentRepository ?? GirviNoticeDocumentRepository(resolvedDb);
  }

  late final AppDatabase _db;
  final String _ticketNo;
  late final GirviRepository _repository;
  late final GirviBillingRepo _billingRepo;
  late final GirviNoticeActionRepository _noticeActionRepository;
  late final GirviCustomerResponseRepository _customerResponseRepository;
  late final GirviNoticeDocumentRepository _noticeDocumentRepository;
  late final GirviInterestPeriodSnapshotRepository
      _interestPeriodSnapshotRepository =
      GirviInterestPeriodSnapshotRepository(_db);

  AppDatabase get database => _db;

  Future<List<RecoveryPledgedItemDetail>> loadRecoveryPledgedItems(
    int girviId,
  ) async {
    final items = await (_db.select(_db.girviLoanItems)
          ..where((item) => item.girviId.equals(girviId))
          ..orderBy([(item) => drift.OrderingTerm.asc(item.serialNo)]))
        .get();
    return [
      for (final item in items)
        RecoveryPledgedItemDetail(
          itemName: item.itemName,
          metalType: item.metalType,
          purity: item.purity,
          pieces: item.pieces,
          netWeight: item.netWeight,
        ),
    ];
  }

  Future<List<RecoveryBankAccountOption>>
      loadActiveRecoveryBankAccounts() async {
    final accounts = await (_db.select(_db.bankAccounts)
          ..where((account) => account.isActive.equals(true))
          ..orderBy([
            (account) => drift.OrderingTerm.desc(account.isPrimary),
            (account) => drift.OrderingTerm.asc(account.accountName),
          ]))
        .get();
    return accounts
        .map(
          (account) => RecoveryBankAccountOption(
            id: account.id,
            label:
                '${account.bankName} · ${account.holderName?.trim().isNotEmpty == true ? account.holderName!.trim() : account.accountName} · ${BankAccountModel.maskAccountNumber(account.accountNumber)}',
          ),
        )
        .toList(growable: false);
  }

  ContactRecoveryState _state = ContactRecoveryState.initial();
  ContactRecoveryState get state => _state;
  bool _isDisposed = false;
  int _loadRevision = 0;

  Future<void> load({bool keepInlineMessage = false}) async {
    if (_isDisposed) return;
    final revision = ++_loadRevision;
    _state = _state.copyWith(
      isLoading: true,
      clearError: true,
      clearInlineMessage: !keepInlineMessage,
    );
    notifyListeners();

    try {
      if (_ticketNo.isEmpty) {
        _state = _state.copyWith(allCases: [], isLoading: false);
        notifyListeners();
        return;
      }
      final selectedLoan = await _repository.getLoanByTicket(_ticketNo);
      if (_isDisposed || revision != _loadRevision) return;
      if (selectedLoan == null) {
        _state = _state.copyWith(allCases: [], isLoading: false);
        notifyListeners();
        return;
      }
      await _repository.syncOverdueStatus();
      final billing = await _billingRepo.fetch();
      final noticeDays = billing.noticeDays <= 0 ? 7 : billing.noticeDays;
      final now = DateTime.now();
      final loans = await _repository.getLoansWithCustomer(
        loanId: selectedLoan.id,
        includeAuctioned: true,
      );
      final workflowIds = await _loadOpenWorkflowIds(
        loans.map((entry) => entry.loan.id).toList(growable: false),
      );

      final candidateAccounts = loans.where((entry) {
        final status = entry.loan.girviStatus;
        if (status == GirviStatus.released ||
            status == GirviStatus.readyForDelivery) {
          return false;
        }
        if (status == GirviStatus.auctioned) return true;
        final quote = entry.interestQuoteAt(now);
        if (!quote.totalPayable.isFinite || quote.totalPayable <= 0.01) {
          return false;
        }
        final maturityDate = entry.loan.maturityDate ??
            GirviLoanModel.addChargeableMonths(
              entry.loan.startDate,
              entry.loan.durationMonths,
            );
        return GirviNoticeEligibility.hasMaturedBalance(
              status: status,
              maturityDate: maturityDate,
              principalDue: entry.principalDue,
              interestDue: quote.interestOutstanding,
              asOf: now,
            ) ||
            workflowIds.contains(entry.loan.id);
      }).toList();
      // Only notice candidates need persisted statement timelines.
      final interestPeriodSnapshots = await _interestPeriodSnapshotRepository
          .synchronizeForLoans(candidateAccounts, asOf: now);
      final paymentHistory = await _loadPaymentHistory(
        candidateAccounts.map((entry) => entry.loan.id).toList(growable: false),
      );
      final actionHistory = await _noticeActionRepository.actionsByGirviIds(
        candidateAccounts.map((entry) => entry.loan.id).toList(growable: false),
      );
      final customerResponses = await _customerResponseRepository.byGirviIds(
        candidateAccounts.map((entry) => entry.loan.id).toList(),
      );
      final noticeDocuments = await _noticeDocumentRepository.byGirviIds(
        candidateAccounts.map((entry) => entry.loan.id).toList(),
      );
      final photoPaths = await _loadItemPhotoPaths(
        candidateAccounts.map((entry) => entry.loan.id).toList(),
      );
      final recoveryDispositionByLoan = <int, GirviRecoveryDisposition?>{};
      for (final account in candidateAccounts.where(
        (entry) => entry.loan.girviStatus == GirviStatus.auctioned,
      )) {
        final items = await (_db.select(_db.girviLoanItems)
              ..where((row) => row.girviId.equals(account.loan.id)))
            .get();
        recoveryDispositionByLoan[account.loan.id] =
            GirviRecoveryDisposition.fromItemStatuses(
          items.map((row) => row.recoveryDispositionStatus),
        );
      }
      final cases = candidateAccounts
          .map(
            (entry) => ContactRecoveryCase(
              account: entry,
              noticePeriodDays: noticeDays,
              now: now,
              latestAction: _latestCurrentNoticeAction(
                actionHistory[entry.loan.id] ?? const [],
              ),
              actionHistory: actionHistory[entry.loan.id] ?? const [],
              customerResponses: customerResponses[entry.loan.id] ?? const [],
              noticeDocuments: noticeDocuments[entry.loan.id] ?? const [],
              paymentHistory: paymentHistory[entry.loan.id] ?? const [],
              interestPeriodSnapshots:
                  interestPeriodSnapshots[entry.loan.id] ?? const [],
              itemPhotoPaths: photoPaths[entry.loan.id] ?? const [],
              recoveryDisposition: recoveryDispositionByLoan[entry.loan.id],
            ),
          )
          .toList();

      if (_isDisposed || revision != _loadRevision) return;

      _state = _state.copyWith(
        allCases: cases,
        isLoading: false,
        clearError: true,
      );
      notifyListeners();
    } catch (error) {
      if (_isDisposed || revision != _loadRevision) return;
      AppLogger.debug('Contact & Recovery load failed: $error');
      _state = _state.copyWith(
        isLoading: false,
        errorMessage: 'Notice and recovery records could not be loaded.',
      );
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _loadRevision++;
    super.dispose();
  }

  GirviNoticeAction? _latestCurrentNoticeAction(
    List<GirviNoticeAction> actions,
  ) {
    final formal =
        actions.where((action) => action.isFormalNoticePreparation).firstOrNull;
    if (formal == null) return null;
    return actions.where((action) {
      if (!GirviNoticeActionTypes.recordableTypes.contains(action.actionType)) {
        return false;
      }
      if (action.isFormalNoticePreparation) return true;
      if (action.noticeActionId != null) {
        return action.noticeActionId == formal.id;
      }
      return !action.actionAt.isBefore(formal.actionAt);
    }).firstOrNull;
  }

  Future<Set<int>> _loadOpenWorkflowIds(List<int> loanIds) async {
    if (loanIds.isEmpty) return <int>{};
    await _noticeActionRepository.ensureSchema();
    final rows = await (_db.select(_db.girviNoticeActions)
          ..where((action) =>
              action.girviId.isIn(loanIds) &
              action.actionType.equals(GirviNoticeActionTypes.noticePrepared)))
        .get();
    return rows.map((row) => row.girviId).toSet();
  }

  Future<Map<int, List<String>>> _loadItemPhotoPaths(List<int> loanIds) async {
    if (loanIds.isEmpty) return const {};

    final items = await (_db.select(_db.girviLoanItems)
          ..where((item) => item.girviId.isIn(loanIds)))
        .get();
    if (items.isEmpty) return const {};

    final itemLoanIds = <int, int>{};
    for (final item in items) {
      itemLoanIds[item.id] = item.girviId;
    }

    final photos = await (_db.select(_db.girviItemPhotos)
          ..where((photo) => photo.itemId.isIn(itemLoanIds.keys.toList()))
          ..orderBy([
            (photo) => drift.OrderingTerm.asc(photo.itemId),
            (photo) => drift.OrderingTerm.asc(photo.sortOrder),
          ]))
        .get();

    final byLoan = <int, List<String>>{};
    for (final photo in photos) {
      final loanId = itemLoanIds[photo.itemId];
      final path = photo.filePath.trim();
      if (loanId != null && path.isNotEmpty) {
        byLoan.putIfAbsent(loanId, () => <String>[]).add(path);
      }
    }
    return byLoan;
  }

  Future<Map<int, List<GirviPaymentModel>>> _loadPaymentHistory(
    List<int> loanIds,
  ) async {
    if (loanIds.isEmpty) return const {};
    return _repository.getPaymentModelsForLoans(loanIds);
  }

  Future<bool> recordNoticeDraft(
    ContactRecoveryCase item,
    String noticeText,
  ) =>
      _runRecordNoticeDraft(item, noticeText);

  Future<bool> recordNoticePrepared(
    ContactRecoveryCase item,
    GirviNoticeType noticeType,
    String noticeText, {
    int? noticePeriodDays,
    String? autoGeneratedText,
    Map<GirviNoticeLanguage, String>? noticeDocuments,
    Map<GirviNoticeLanguage, String>? autoGeneratedDocuments,
    String? brandingSnapshot,
    GirviNoticeLanguage primaryLanguage = GirviNoticeLanguage.english,
  }) =>
      _runRecordNoticePrepared(item, noticeType, noticeText,
          noticePeriodDays: noticePeriodDays,
          autoGeneratedText: autoGeneratedText,
          noticeDocuments: noticeDocuments,
          autoGeneratedDocuments: autoGeneratedDocuments,
          brandingSnapshot: brandingSnapshot,
          primaryLanguage: primaryLanguage);

  Future<bool> recordNoticeDeliveryProof({
    required ContactRecoveryCase item,
    required GirviNoticeType noticeType,
    required String noticeText,
    required String actionType,
    required String deliveryChannel,
    required String deliveryStatus,
    GirviNoticeLanguage? noticeLanguage,
    int? noticeActionId,
    String? deliveryReference,
    DateTime? deliveredAt,
  }) =>
      _runRecordNoticeDeliveryProof(
          item: item,
          noticeType: noticeType,
          noticeText: noticeText,
          actionType: actionType,
          deliveryChannel: deliveryChannel,
          deliveryStatus: deliveryStatus,
          noticeLanguage: noticeLanguage,
          noticeActionId: noticeActionId,
          deliveryReference: deliveryReference,
          deliveredAt: deliveredAt);

  Future<bool> recordCustomerResponse({
    required ContactRecoveryCase item,
    required GirviNoticeAction notice,
    required GirviCustomerResponseKind kind,
    required GirviContactChannel channel,
    required String responseText,
    DateTime? promiseDueAt,
  }) =>
      _runRecordCustomerResponse(
          item: item,
          notice: notice,
          kind: kind,
          channel: channel,
          responseText: responseText,
          promiseDueAt: promiseDueAt);

  Future<bool> resolveCustomerFollowUp({
    required ContactRecoveryCase item,
    required int responseId,
    required GirviPromiseStatus status,
    String? resolutionNote,
  }) =>
      _runResolveCustomerFollowUp(
          item: item,
          responseId: responseId,
          status: status,
          resolutionNote: resolutionNote);

  Future<bool> completeItemRecovery({
    required ContactRecoveryCase item,
    required double recoveredAmount,
    String note = '',
    String? paymentMode,
    String dispositionMethod = 'MELTED',
    int? bankAccountId,
  }) =>
      _runCompleteItemRecovery(
          item: item,
          recoveredAmount: recoveredAmount,
          note: note,
          paymentMode: paymentMode,
          dispositionMethod: dispositionMethod,
          bankAccountId: bankAccountId);

  void showInlineMessage(String message) => _runShowInlineMessage(message);

  void dismissInlineMessage() => _runDismissInlineMessage();
}
