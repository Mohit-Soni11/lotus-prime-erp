import 'package:flutter/material.dart';

import 'package:lotus_erp/features/sales/return_reversal/application/return_reversal_line_inspection.dart';
import 'package:lotus_erp/features/sales/return_reversal/application/return_reversal_state.dart';
import 'package:lotus_erp/features/sales/return_reversal/application/return_reversal_workflow_step.dart';
import 'package:lotus_erp/features/sales/return_reversal/domain/models/return_reversal_operation_type.dart';
import 'package:lotus_erp/features/sales/return_reversal/domain/models/return_reversal_process.dart';
import 'package:lotus_erp/features/sales/return_reversal/domain/models/return_reversal_return_reason.dart';
import 'package:lotus_erp/features/sales/return_reversal/domain/models/return_reversal_source_document.dart';
import 'package:lotus_erp/features/sales/return_reversal/domain/repositories/return_reversal_repository.dart';
part 'return_reversal_source_document.dart';

class ReturnReversalController extends ChangeNotifier {
  void _publishChange() => notifyListeners();

  final ReturnReversalRepository _repository;

  ReturnReversalState _state = const ReturnReversalState.initial();
  final TextEditingController customerMobileCtrl = TextEditingController();
  final TextEditingController customerNameCtrl = TextEditingController();
  final TextEditingController sourceDocumentNumberCtrl =
      TextEditingController();
  final TextEditingController customerAddressCtrl = TextEditingController();
  bool _customerRequestedReturn = false;
  bool get customerRequestedReturn => _customerRequestedReturn;

  void setCustomerRequestedReturn(bool value) {
    if (_customerRequestedReturn == value || _state.isProcessing) return;
    _customerRequestedReturn = value;
    notifyListeners();
  }

  ReturnReversalController({
    required ReturnReversalRepository repository,
  }) : _repository = repository {
    customerMobileCtrl.addListener(notifyListeners);
    customerNameCtrl.addListener(notifyListeners);
    sourceDocumentNumberCtrl.addListener(notifyListeners);
    customerAddressCtrl.addListener(notifyListeners);
  }

  ReturnReversalState get state => _state;

  bool get isCurrentWorkspacePosted => _state.lastProcessResult != null;

  Future<bool> postCurrentWorkspaceIfNeeded() async {
    if (isCurrentWorkspacePosted) {
      return true;
    }
    await processReturn();
    return isCurrentWorkspacePosted;
  }

  void startNewWorkspace() {
    _customerRequestedReturn = false;
    customerMobileCtrl.clear();
    customerNameCtrl.clear();
    sourceDocumentNumberCtrl.clear();
    customerAddressCtrl.clear();
    _setState(
      _state.copyWith(
        lookupResult: const ReturnReversalLookupResult.empty(),
        activeWorkflowStep: ReturnReversalWorkflowStep.invoiceItems,
        isProcessing: false,
        isSearching: false,
        clearSelectedSourceDocument: true,
        clearReturnCartLineNumbers: true,
        clearActiveInspectionLineNo: true,
        clearLineInspectionDrafts: true,
        clearLastProcessResult: true,
        clearError: true,
        clearLookupMessage: true,
        clearProcessMessage: true,
      ),
    );
  }

  Future<void> load() async {
    _setState(_state.copyWith(isLoading: true, clearError: true));

    try {
      final summary = await _repository.fetchTransactionSummary();
      _setState(
        _state.copyWith(
          summary: summary,
          isLoading: false,
          clearError: true,
        ),
      );
    } catch (exception) {
      _setState(
        _state.copyWith(
          isLoading: false,
          errorMessage: exception.toString(),
        ),
      );
    }
  }

  void selectOperationType(ReturnReversalOperationType operationType) {
    if (_state.operationType == operationType) {
      return;
    }

    sourceDocumentNumberCtrl.clear();
    _customerRequestedReturn = false;
    _setState(
      _state.copyWith(
        operationType: operationType,
        activeWorkflowStep: ReturnReversalWorkflowStep.invoiceItems,
        lookupResult: const ReturnReversalLookupResult.empty(),
        clearSelectedSourceDocument: true,
        clearReturnCartLineNumbers: true,
        clearActiveInspectionLineNo: true,
        clearLineInspectionDrafts: true,
        clearLookupMessage: true,
        clearProcessMessage: true,
        clearLastProcessResult: true,
      ),
    );
  }

  Future<void> searchRecords() async {
    final sourceNumber = sourceDocumentNumberCtrl.text.trim();
    final mobile = customerMobileCtrl.text.trim();
    final customerName = customerNameCtrl.text.trim();

    if (sourceNumber.isEmpty && mobile.isEmpty && customerName.isEmpty) {
      _setState(
        _state.copyWith(
          lookupMessage:
              'Enter a mobile number, customer name, or source document number.',
          clearError: true,
        ),
      );
      return;
    }

    _setState(
      _state.copyWith(
        isSearching: true,
        clearError: true,
        clearLookupMessage: true,
      ),
    );

    try {
      if (sourceNumber.isNotEmpty) {
        await _loadSourceDocument(sourceNumber);
        return;
      }

      final result = mobile.isNotEmpty
          ? await _repository.findCustomerHistoryByMobile(mobile)
          : await _repository.findCustomerHistoryByName(customerName);
      final preferredDocument = _preferredDocument(result);
      if (preferredDocument != null) {
        _hydrateCustomerFields(preferredDocument);
        sourceDocumentNumberCtrl.text = preferredDocument.documentNo;
      }
      final returnCartLineNumbers = _defaultCartLineNumbersFor(
        preferredDocument,
      );
      _setState(
        _state.copyWith(
          lookupResult: result,
          selectedSourceDocument: preferredDocument,
          clearSelectedSourceDocument: preferredDocument == null,
          returnCartLineNumbers: returnCartLineNumbers,
          activeInspectionLineNo: _firstLineNoFor(preferredDocument),
          clearActiveInspectionLineNo: preferredDocument == null,
          lineInspectionDrafts: _inspectionDraftsFor(preferredDocument),
          isSearching: false,
          lookupMessage:
              _hasAllowedDocuments(result) ? null : _emptyLookupMessage,
          clearProcessMessage: true,
        ),
      );
    } catch (exception) {
      _setState(
        _state.copyWith(
          isSearching: false,
          errorMessage: exception.toString(),
        ),
      );
    }
  }

  void selectSourceDocument(ReturnReversalSourceDocument document) {
    _hydrateCustomerFields(document);
    sourceDocumentNumberCtrl.text = document.documentNo;
    _setState(
      _state.copyWith(
        selectedSourceDocument: document,
        returnCartLineNumbers: _defaultCartLineNumbersFor(document),
        activeInspectionLineNo: _firstLineNoFor(document),
        lineInspectionDrafts: _inspectionDraftsFor(document),
        clearLookupMessage: true,
        clearProcessMessage: true,
      ),
    );
  }

  void selectWorkflowStep(ReturnReversalWorkflowStep step) {
    if (_state.activeWorkflowStep == step) {
      return;
    }
    _setState(_state.copyWith(activeWorkflowStep: step));
  }

  void selectInspectionLine(int lineNo) {
    final lineItem = _lineItemByNo(lineNo);
    if (lineItem == null || _state.activeInspectionLineNo == lineNo) {
      return;
    }
    _setState(_state.copyWith(activeInspectionLineNo: lineNo));
  }

  void updateReceivedNetWeight(int lineNo, double receivedNetWeight) {
    if (_lineItemByNo(lineNo)?.isReversed ?? false) {
      return;
    }
    final draft = _draftForLine(lineNo);
    if (draft == null) {
      return;
    }
    final sanitizedWeight = receivedNetWeight.isFinite
        ? receivedNetWeight.clamp(0, double.infinity).toDouble()
        : draft.receivedNetWeight;
    _updateInspectionDraft(
      lineNo,
      draft.copyWith(receivedNetWeight: sanitizedWeight),
    );
  }

  void setHuidMatched(int lineNo, bool matched) {
    if (_lineItemByNo(lineNo)?.isReversed ?? false) {
      return;
    }
    final draft = _draftForLine(lineNo);
    if (draft == null) {
      return;
    }
    _updateInspectionDraft(lineNo, draft.copyWith(huidMatched: matched));
  }

  void setUnitMatched(int lineNo, bool matched) {
    if (_lineItemByNo(lineNo)?.isReversed ?? false) {
      return;
    }
    final draft = _draftForLine(lineNo);
    if (draft == null) {
      return;
    }
    _updateInspectionDraft(lineNo, draft.copyWith(unitMatched: matched));
  }

  void setLineMakingReturn(int lineNo, bool includeMakingCharge) {
    if (_lineItemByNo(lineNo)?.isReversed ?? false) {
      return;
    }
    final draft = _draftForLine(lineNo);
    if (draft == null) {
      return;
    }
    _updateInspectionDraft(
      lineNo,
      draft.copyWith(includeMakingCharge: includeMakingCharge),
    );
  }

  void setStockRoute(int lineNo, ReturnReversalStockRoute route) {
    if (_lineItemByNo(lineNo)?.isReversed ?? false) {
      return;
    }
    final draft = _draftForLine(lineNo);
    if (draft == null) {
      return;
    }
    _updateInspectionDraft(lineNo, draft.copyWith(stockRoute: route));
  }

  void addLineToReturnCart(int lineNo) {
    final lineItem = _lineItemByNo(lineNo);
    if (lineItem == null ||
        lineItem.isReversed ||
        _draftForLine(lineNo) == null) {
      if (lineItem?.isReversed ?? false) {
        _setState(
          _state.copyWith(
            lookupMessage:
                'Line $lineNo is already processed in ${lineItem!.reversalVoucherNo}.',
            clearError: true,
          ),
        );
      }
      return;
    }
    final cartLineNumbers = Set<int>.from(_state.returnCartLineNumbers)
      ..add(lineNo);
    _setState(
      _state.copyWith(
        returnCartLineNumbers: cartLineNumbers,
        clearLookupMessage: true,
        clearProcessMessage: true,
      ),
    );
  }

  void removeLineFromReturnCart(int lineNo) {
    if (!_state.returnCartLineNumbers.contains(lineNo)) {
      return;
    }
    final cartLineNumbers = Set<int>.from(_state.returnCartLineNumbers)
      ..remove(lineNo);
    _setState(
      _state.copyWith(
        returnCartLineNumbers: cartLineNumbers,
      ),
    );
  }

  bool isLineInReturnCart(int lineNo) {
    return _state.returnCartLineNumbers.contains(lineNo);
  }

  Future<void> processReturn(
      {double? confirmedRecovery,
      int? recoveryAccountId,
      ReturnReversalSettlementMode mode =
          ReturnReversalSettlementMode.refundPayable,
      String reason = ''}) async {
    if (_state.isProcessing) return;
    final document = _state.selectedSourceDocument;
    if (document == null) {
      _setState(
        _state.copyWith(
          lookupMessage: 'Select a source document before processing.',
          clearError: true,
        ),
      );
      return;
    }

    final cartLines = _state.returnCartLineItems
        .where((line) => !line.isReversed)
        .toList(growable: false);
    if (cartLines.isEmpty) {
      _setState(
        _state.copyWith(
          lookupMessage: _state.operationType.isBookingCancellation
              ? 'Select a pending advance booking before cancellation.'
              : 'Add at least one pending item to the return cart.',
          clearError: true,
        ),
      );
      return;
    }

    final lineInputs = [
      for (final line in cartLines) _processInputForLine(line),
    ];

    _setState(
      _state.copyWith(
        isProcessing: true,
        clearError: true,
        clearLookupMessage: true,
        clearProcessMessage: true,
        clearLastProcessResult: true,
      ),
    );

    try {
      final result = await _repository.processReturn(
        ReturnReversalProcessRequest(
          operationType: _state.operationType,
          sourceDocument: document,
          lines: lineInputs,
          confirmedRecovery: confirmedRecovery,
          recoveryAccountId: recoveryAccountId,
          settlementMode: mode,
          operatorNote:
              document.type == ReturnReversalSourceDocumentType.customerPurchase
                  ? reason
                  : _state.operationType ==
                              ReturnReversalOperationType.salesReturn &&
                          _customerRequestedReturn
                      ? customerRequestedReturnNote
                      : '',
        ),
      );
      final summary = await _repository.fetchTransactionSummary();
      final refreshedDocument =
          await _repository.findSourceDocumentByNumber(document.documentNo);
      final effectiveDocument = refreshedDocument ?? document;
      _hydrateCustomerFields(effectiveDocument);
      if (sourceDocumentNumberCtrl.text != effectiveDocument.documentNo) {
        sourceDocumentNumberCtrl.text = effectiveDocument.documentNo;
      }

      _setState(
        _state.copyWith(
          summary: summary,
          lookupResult: _replaceLookupDocument(
            _state.lookupResult,
            effectiveDocument,
          ),
          selectedSourceDocument: effectiveDocument,
          clearReturnCartLineNumbers: true,
          activeInspectionLineNo: _firstLineNoFor(effectiveDocument),
          lineInspectionDrafts: _inspectionDraftsFor(effectiveDocument),
          isProcessing: false,
          lastProcessResult: result,
          processMessage: _processSuccessMessage(result),
          clearError: true,
          clearLookupMessage: true,
        ),
      );
    } catch (exception) {
      _setState(
        _state.copyWith(
          isProcessing: false,
          errorMessage: exception.toString(),
        ),
      );
    }
  }

  @override
  void dispose() {
    customerMobileCtrl.dispose();
    customerNameCtrl.dispose();
    sourceDocumentNumberCtrl.dispose();
    customerAddressCtrl.dispose();
    super.dispose();
  }
}
