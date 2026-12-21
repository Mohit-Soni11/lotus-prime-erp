part of 'return_reversal_controller.dart';

extension _ReturnReversalSourceDocument on ReturnReversalController {
  Future<void> _loadSourceDocument(String sourceNumber) async {
    final document = await _repository.findSourceDocumentByNumber(sourceNumber);
    if (document == null) {
      _setState(
        _state.copyWith(
          isSearching: false,
          clearSelectedSourceDocument: true,
          clearReturnCartLineNumbers: true,
          clearActiveInspectionLineNo: true,
          clearLineInspectionDrafts: true,
          lookupMessage: 'No document found for $sourceNumber.',
        ),
      );
      return;
    }

    if (!_state.operationType.acceptsSourceType(document.type)) {
      _setState(
        _state.copyWith(
          isSearching: false,
          lookupResult: _lookupResultFor(document),
          clearSelectedSourceDocument: true,
          clearReturnCartLineNumbers: true,
          clearActiveInspectionLineNo: true,
          clearLineInspectionDrafts: true,
          lookupMessage: _sourceMismatchMessage(document),
        ),
      );
      return;
    }

    _hydrateCustomerFields(document);
    _setState(
      _state.copyWith(
        lookupResult: _lookupResultFor(document),
        selectedSourceDocument: document,
        returnCartLineNumbers: _defaultCartLineNumbersFor(document),
        activeInspectionLineNo: _firstLineNoFor(document),
        lineInspectionDrafts: _inspectionDraftsFor(document),
        isSearching: false,
        clearLookupMessage: true,
        clearProcessMessage: true,
      ),
    );
  }

  int? _firstLineNoFor(ReturnReversalSourceDocument? document) {
    if (document == null || document.lineItems.isEmpty) {
      return null;
    }
    for (final line in document.lineItems) {
      if (!line.isReversed) {
        return line.lineNo;
      }
    }
    return document.lineItems.first.lineNo;
  }

  Map<int, ReturnReversalLineInspectionDraft> _inspectionDraftsFor(
    ReturnReversalSourceDocument? document,
  ) {
    if (document == null) {
      return const {};
    }
    return {
      for (final lineItem in document.lineItems)
        lineItem.lineNo: ReturnReversalLineInspectionDraft.fromLine(lineItem),
    };
  }

  Set<int> _defaultCartLineNumbersFor(
    ReturnReversalSourceDocument? document,
  ) {
    if (!_isBookingCancellationSource(document)) {
      return const {};
    }
    return {
      for (final lineItem in document!.lineItems)
        if (!lineItem.isReversed) lineItem.lineNo,
    };
  }

  bool _isBookingCancellationSource(ReturnReversalSourceDocument? document) {
    return _state.operationType.isBookingCancellation &&
        document?.type == ReturnReversalSourceDocumentType.advanceBooking;
  }

  ReturnReversalSourceLineItem? _lineItemByNo(int lineNo) {
    final document = _state.selectedSourceDocument;
    if (document == null) {
      return null;
    }
    for (final line in document.lineItems) {
      if (line.lineNo == lineNo) {
        return line;
      }
    }
    return null;
  }

  ReturnReversalLineInspectionDraft? _draftForLine(int lineNo) {
    final lineItem = _lineItemByNo(lineNo);
    if (lineItem == null) {
      return null;
    }
    return _state.lineInspectionDrafts[lineNo] ??
        ReturnReversalLineInspectionDraft.fromLine(lineItem);
  }

  ReturnReversalProcessLineInput _processInputForLine(
    ReturnReversalSourceLineItem line,
  ) {
    if (_isBookingCancellationSource(_state.selectedSourceDocument)) {
      return ReturnReversalProcessLineInput(
        sourceLineNo: line.lineNo,
        receivedNetWeight: line.netWeight > 0 ? line.netWeight : 0,
        huidMatched: true,
        unitMatched: true,
        includeMakingCharge: false,
        stockDisposition: ReturnReversalStockDisposition.notApplicable,
      );
    }

    final draft = _draftForLine(line.lineNo) ??
        ReturnReversalLineInspectionDraft.fromLine(line);
    return ReturnReversalProcessLineInput(
      sourceLineNo: line.lineNo,
      receivedNetWeight: draft.receivedNetWeight,
      huidMatched: draft.huidMatched,
      unitMatched: draft.unitMatched,
      includeMakingCharge: draft.includeMakingCharge,
      stockDisposition: _state.selectedSourceDocument?.type ==
              ReturnReversalSourceDocumentType.customerPurchase
          ? ReturnReversalStockDisposition.notApplicable
          : draft.stockRoute.disposition,
    );
  }

  String _processSuccessMessage(ReturnReversalProcessResult result) {
    final amount = result.returnValue.round();
    if (_state.operationType.isBookingCancellation) {
      return '${result.voucherNo} posted for ${result.processedLineCount} booking line(s). Refund value Rs $amount.';
    }
    return '${result.voucherNo} posted for ${result.processedLineCount} item(s). Return value Rs $amount.';
  }

  void _updateInspectionDraft(
    int lineNo,
    ReturnReversalLineInspectionDraft draft,
  ) {
    final drafts = Map<int, ReturnReversalLineInspectionDraft>.from(
      _state.lineInspectionDrafts,
    )..[lineNo] = draft;
    _setState(_state.copyWith(lineInspectionDrafts: drafts));
  }

  ReturnReversalSourceDocument? _preferredDocument(
    ReturnReversalLookupResult result,
  ) {
    return switch (_state.operationType) {
      ReturnReversalOperationType.salesReturn => result.salesInvoices.isNotEmpty
          ? result.salesInvoices.first
          : result.customerPurchases.isNotEmpty
              ? result.customerPurchases.first
              : null,
      ReturnReversalOperationType.bookingCancellation =>
        result.advanceBookings.isNotEmpty ? result.advanceBookings.first : null,
    };
  }

  bool _hasAllowedDocuments(ReturnReversalLookupResult result) {
    return switch (_state.operationType) {
      ReturnReversalOperationType.salesReturn =>
        result.salesInvoices.isNotEmpty || result.customerPurchases.isNotEmpty,
      ReturnReversalOperationType.bookingCancellation =>
        result.advanceBookings.isNotEmpty,
    };
  }

  String get _emptyLookupMessage {
    return switch (_state.operationType) {
      ReturnReversalOperationType.salesReturn =>
        'No sales or purchase return records found.',
      ReturnReversalOperationType.bookingCancellation =>
        'No booking cancellation records found.',
    };
  }

  ReturnReversalLookupResult _lookupResultFor(
    ReturnReversalSourceDocument document,
  ) {
    return ReturnReversalLookupResult(
      salesInvoices:
          document.type == ReturnReversalSourceDocumentType.salesInvoice
              ? [document]
              : const [],
      advanceBookings:
          document.type == ReturnReversalSourceDocumentType.advanceBooking
              ? [document]
              : const [],
      customerPurchases:
          document.type == ReturnReversalSourceDocumentType.customerPurchase
              ? [document]
              : const [],
    );
  }

  ReturnReversalLookupResult _replaceLookupDocument(
    ReturnReversalLookupResult result,
    ReturnReversalSourceDocument document,
  ) {
    List<ReturnReversalSourceDocument> replaceIn(
      List<ReturnReversalSourceDocument> documents,
    ) {
      var replaced = false;
      final updated = [
        for (final current in documents)
          if (current.type == document.type && current.id == document.id) ...[
            document,
          ] else
            current,
      ];
      replaced = documents.any(
        (current) => current.type == document.type && current.id == document.id,
      );
      return replaced ? updated : [document, ...documents];
    }

    return switch (document.type) {
      ReturnReversalSourceDocumentType.salesInvoice =>
        ReturnReversalLookupResult(
          salesInvoices: replaceIn(result.salesInvoices),
          advanceBookings: result.advanceBookings,
          customerPurchases: result.customerPurchases,
        ),
      ReturnReversalSourceDocumentType.advanceBooking =>
        ReturnReversalLookupResult(
          salesInvoices: result.salesInvoices,
          advanceBookings: replaceIn(result.advanceBookings),
          customerPurchases: result.customerPurchases,
        ),
      ReturnReversalSourceDocumentType.customerPurchase =>
        ReturnReversalLookupResult(
          salesInvoices: result.salesInvoices,
          advanceBookings: result.advanceBookings,
          customerPurchases: replaceIn(result.customerPurchases),
        ),
    };
  }

  String _sourceMismatchMessage(ReturnReversalSourceDocument document) {
    final sourceLabel = document.type.label.toLowerCase();
    return switch (_state.operationType) {
      ReturnReversalOperationType.salesReturn =>
        '$sourceLabel is not available in Return setup. Use Cancellation setup for bookings.',
      ReturnReversalOperationType.bookingCancellation =>
        '$sourceLabel is not available in Cancellation setup. Use Return setup for sales or purchase returns.',
    };
  }

  void _hydrateCustomerFields(ReturnReversalSourceDocument document) {
    if (customerMobileCtrl.text != document.mobile) {
      customerMobileCtrl.text = document.mobile;
    }
    if (customerNameCtrl.text != document.customerName) {
      customerNameCtrl.text = document.customerName;
    }
    if (customerAddressCtrl.text != document.address) {
      customerAddressCtrl.text = document.address;
    }
  }

  void _setState(ReturnReversalState state) {
    _state = state;
    _publishChange();
  }
}
