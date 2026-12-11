part of '../girvi_account_detail_screen.dart';

extension _GirviAccountDocumentActions on _GirviAccountDetailScreenState {
  Future<void> _previewGirviInvoice() async {
    final account = _controller.account;
    if (account == null || _openingGirviInvoice) return;

    _setOpeningGirviInvoice(true);
    try {
      final kind = await _chooseAccountPdfKind(account);
      if (!mounted || kind == null || widget.loanId != account.loan.id) return;
      await showGirviPdfPreview(
        context: context,
        loadPdf: () => _buildAccountPdf(account, kind),
        title: '${kind.title} PDF',
        subtitle: account.loan.ticketNo,
        errorMessage: kind == GirviAccountPdfKind.originalInvoice
            ? 'The original Girvi invoice is unavailable. Restore the saved PDF.'
            : 'Account PDF could not be opened.',
      );
    } on _IssuedInvoiceMissing {
      if (mounted) {
        _showMessage(
            'The original issued invoice PDF is unavailable. Please restore the saved document.');
      }
    } catch (_) {
      if (mounted) _showMessage('Account PDF could not be opened.');
    } finally {
      _setOpeningGirviInvoice(false);
    }
  }

  Future<Uint8List> _buildGirviInvoicePdf(
    GirviLoanWithCustomer account,
  ) async {
    final savedBytes = await const GirviInvoiceDocumentStore().readInvoice(
      loanId: account.loan.id,
      ticketNo: account.loan.ticketNo,
    );
    if (savedBytes == null) throw const _IssuedInvoiceMissing();
    final disposition = GirviRecoveryDisposition.fromDb(
      _controller.recoveryClosure?.disposition,
    );
    const stamp = GirviRecoveryPdfStampService();
    if (disposition != null) return stamp.stamp(savedBytes, disposition);
    if (account.loan.girviStatus == GirviStatus.readyForDelivery ||
        account.loan.girviStatus == GirviStatus.released ||
        account.loan.deliveredAt != null) {
      return stamp.stampReleased(
        savedBytes,
        delivered: account.loan.deliveredAt != null,
      );
    }
    return savedBytes;
  }

  Future<void> _printGirviInvoice() async {
    final account = _controller.account;
    if (account == null || _printingGirviInvoice) return;

    _setPrintingGirviInvoice(true);
    try {
      final kind = await _chooseAccountPdfKind(account, forPrint: true);
      if (!mounted || kind == null || widget.loanId != account.loan.id) return;
      final bytes = await _buildAccountPdf(account, kind);
      if (!mounted || widget.loanId != account.loan.id) return;

      await Printing.layoutPdf(
        name:
            'girvi_${kind.fileSuffix}_${_safePdfName(account.loan.ticketNo)}.pdf',
        onLayout: (_) async => bytes,
      );
    } on _IssuedInvoiceMissing {
      if (mounted) {
        _showMessage(
            'The original issued invoice PDF is unavailable. Please restore the saved document.');
      }
    } catch (_) {
      if (mounted) _showMessage('Account PDF could not be printed.');
    } finally {
      _setPrintingGirviInvoice(false);
    }
  }
}

class _IssuedInvoiceMissing implements Exception {
  const _IssuedInvoiceMissing();
}
