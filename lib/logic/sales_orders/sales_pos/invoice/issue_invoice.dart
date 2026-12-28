part of '../pos_invoice_controller.dart';

extension _IssueInvoice on PosInvoiceController {
  Future<void> _saveBillToDatabase(PosInvoiceModel inv) async {
    if (isSavedToDb) return;

    final editingBillId = billing.editingBillId;
    if (!billing.isCurrentSaleCommitted || editingBillId != null) {
      final issue = SalesInvoiceTaxPolicy.recipientIssue(
          type: inv.billType,
          taxableAmount: inv.taxableAmount,
          gstin: inv.customerGstin,
          name: inv.customerName,
          address: inv.printCustomerAddress,
          requested: inv.recipientDetailsRequested);
      if (issue != null) throw StateError(issue);
    }
    if (editingBillId != null) {
      final lockedBill = await (_db.select(_db.bills)
            ..where((tbl) => tbl.id.equals(editingBillId)))
          .getSingleOrNull();
      final lockedInvoiceNumber = lockedBill?.billNo ?? inv.invoiceNumber;
      await _checkoutRepo.updateSale(
        billId: editingBillId,
        expectedReceipts: billing.laterReceipts,
        invoice: inv,
        customerId: billing.selectedCustomer?.id,
      );
      savedBillDbId = editingBillId;
      _saleRevisionAwaitingArchive = true;
      invoice = lockedInvoiceNumber == inv.invoiceNumber
          ? inv
          : _copyInvoiceWithNumber(inv, lockedInvoiceNumber);
      await _syncPrintableInvoiceLinesFromDatabase();
      billing.markCurrentSaleCommitted(lockedInvoiceNumber);
      isSavedToDb = true;
      return;
    }

    if (billing.isCurrentSaleCommitted) {
      final existingBill = await (_db.select(_db.bills)
            ..where((tbl) => tbl.billNo.equals(inv.invoiceNumber)))
          .getSingleOrNull();
      if (existingBill == null) {
        throw StateError(
          'The finalized invoice ${inv.invoiceNumber} is missing from the database. Verify the sale before printing or exporting.',
        );
      }
      savedBillDbId = existingBill.id;
      await _syncPrintableInvoiceLinesFromDatabase();
      isSavedToDb = true;
      return;
    }

    // --- Insert the bill header record. ---
    final result = await _checkoutRepo.finalizeSale(
      invoice: inv,
      customerId: billing.selectedCustomer?.id,
      sourceAdvanceOrderId: billing.convertedAdvanceOrderId,
      sourceAdvanceOrderNo: billing.convertedAdvanceOrderNo,
    );

    savedBillDbId = result.billId;
    _newSaleAwaitingArchive = true;

    billing.markCurrentSaleCommitted(result.invoiceNumber);
    billing.updateInvoiceSequencePreview(result.invoiceSequence + 1);
    billing.finishAdvanceConversion();

    if (result.invoiceNumber != inv.invoiceNumber) {
      invoice = _copyInvoiceWithNumber(inv, result.invoiceNumber);
    } else {
      invoice = inv;
    }
    await _syncPrintableInvoiceLinesFromDatabase();

    isSavedToDb = true;
  }

  Future<void> _syncPrintableInvoiceLinesFromDatabase() async {
    final billId = savedBillDbId;
    final currentInvoice = invoice;
    if (billId == null || currentInvoice == null) {
      return;
    }

    final persistedItems = await _checkoutRepo.fetchPrintableSaleItems(billId);
    if (persistedItems.isEmpty) {
      return;
    }

    invoice = _copyInvoiceWithSaleItems(currentInvoice, persistedItems);
  }

  Future<void> _ensureFinalized() {
    final inProgress = _finalizationFuture;
    if (inProgress != null) return inProgress;

    final future = _finalizeInvoiceIfNeeded();
    _finalizationFuture = future.whenComplete(() => _finalizationFuture = null);
    return _finalizationFuture!;
  }

  Future<void> _finalizeInvoiceIfNeeded() async {
    if (isSavedToDb && isIssuedPdfSaved && pdfBytes != null) return;
    if (invoice == null) {
      await generateInvoice();
    }
    if (invoice == null) {
      throw StateError('The invoice preview could not be prepared.');
    }
    try {
      await _saveBillToDatabase(invoice!);
      if (_newSaleAwaitingArchive || _saleRevisionAwaitingArchive) {
        final billId = savedBillDbId;
        final issuedInvoice = invoice;
        if (billId == null || issuedInvoice == null) {
          throw StateError('The issued invoice could not be archived.');
        }
        // The workspace previews one metal at a time. Issue the complete
        // invoice so every metal page is preserved in the archived document.
        final bytes = await _buildPdf(
          issuedInvoice,
          selectedFormat,
          includeAllMetals: true,
        );
        pdfBytes = await _issuedDocumentStore.issue(
          billId: billId,
          billNo: issuedInvoice.invoiceNumber,
          previewBytes: bytes,
          revision: _saleRevisionAwaitingArchive,
          templateId: selectedTemplateId,
          format: selectedFormat.name,
          paidAmount: issuedInvoice.totalPaid,
          dueAmount: issuedInvoice.balanceDue,
          customerAddress: issuedInvoice.printCustomerAddress,
          recipientDetailsRequested: issuedInvoice.recipientDetailsRequested,
        );
        _newSaleAwaitingArchive = false;
        _saleRevisionAwaitingArchive = false;
        isIssuedPdfSaved = true;
        notifyListeners();
      } else if (savedBillDbId != null) {
        pdfBytes = await _issuedDocumentStore.require(
          billId: savedBillDbId!,
          billNo: invoice!.invoiceNumber,
        );
        isIssuedPdfSaved = true;
        notifyListeners();
      }
    } catch (e) {
      errorMessage = e.toString();
      isIssuedPdfSaved = false;
      genState = invoice != null && pdfBytes != null
          ? InvoiceGenState.ready
          : InvoiceGenState.error;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> _generateInvoice() async {
    genState = InvoiceGenState.generating;
    errorMessage = null;
    if (!billing.isCurrentSaleCommitted) {
      isSavedToDb = false;
      isIssuedPdfSaved = false;
      savedBillDbId = null;
      _newSaleAwaitingArchive = false;
      _saleRevisionAwaitingArchive = false;
    }
    notifyListeners();
    try {
      await Future.wait([
        _fetchRealShopData(),
        _syncNextInvoicePreview(),
      ]);

      dueDate = billing.promiseDate;
      invoice = _buildInvoiceSnapshot();
      await _loadMetalBillingSettings(invoice!);

      if (billing.isCurrentSaleCommitted && billing.editingBillId == null) {
        final existingBill = await (_db.select(_db.bills)
              ..where((bill) => bill.billNo.equals(invoice!.invoiceNumber)))
            .getSingleOrNull();
        if (existingBill != null) {
          savedBillDbId = existingBill.id;
          isSavedToDb = true;
          pdfBytes = await _issuedDocumentStore.require(
            billId: existingBill.id,
            billNo: existingBill.billNo,
          );
          isIssuedPdfSaved = true;
          genState = InvoiceGenState.ready;
          notifyListeners();
          return;
        }
      }

      await _refreshActivePreviewPdf();
      genState = InvoiceGenState.ready;
    } catch (e) {
      errorMessage = e.toString();
      genState = InvoiceGenState.error;
    }
    notifyListeners();
  }
}
