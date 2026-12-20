part of '../interest_calc_screen.dart';

extension InterestDocumentActions on _InterestCalcScreenState {
  Future<void> _showSettlementSavedDialog(
    int loanId, {
    bool delivered = false,
  }) {
    final title = delivered ? 'Delivery Completed' : 'Settlement Saved';
    final message = delivered
        ? 'The pledged item has been marked as delivered. You can view, print, or save the complete Girvi document set now.'
        : 'Final settlement is complete and the Girvi ticket is ready for delivery. You can view, print, or save the payment and release document now.';

    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: GirviColors.cardBg,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 6),
          actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: GirviColors.success.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: const Icon(
                  Icons.check_circle_rounded,
                  color: GirviColors.success,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.manrope(
                    color: GirviColors.textDark,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          content: SizedBox(
            width: 460,
            child: Text(
              message,
              style: GoogleFonts.inter(
                color: GirviColors.textBody,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(
                'Close',
                style: GoogleFonts.inter(
                  color: GirviColors.textMuted,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await _saveGirviReleaseDocumentForLoan(loanId);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: GirviColors.info,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.download_rounded, size: 17),
              label: Text(
                'Save PDF',
                style: GoogleFonts.inter(fontWeight: FontWeight.w900),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await _printGirviReleaseDocumentForLoan(loanId);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: GirviColors.warning,
                foregroundColor: GirviColors.textDark,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.print_rounded, size: 17),
              label: Text(
                'Print',
                style: GoogleFonts.inter(fontWeight: FontWeight.w900),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                Navigator.of(dialogContext).pop();
                await _previewGirviReleaseDocumentForLoan(loanId);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: GirviColors.success,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              icon: const Icon(Icons.visibility_rounded, size: 17),
              label: Text(
                'View Document',
                style: GoogleFonts.inter(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<Uint8List?> _buildGirviReleaseDocumentPdfForLoan(
    int loanId, {
    String? templateId,
  }) async {
    final repo = _services.loans;
    final accounts = await repo.getLoansWithCustomer(loanId: loanId);
    if (accounts.isEmpty) return null;
    final account = accounts.single;
    final draft = await _services.profiles.fetchGirviInvoiceDraft(
      customerId: account.loan.customerId,
      loanId: loanId,
    );
    if (draft == null) return null;

    final selectedTemplateId = templateId ??
        await _selectGirviDocumentTemplate(
          title: 'Select Girvi PDF Design',
          actionLabel: 'Use Design',
        );
    if (selectedTemplateId == null) return null;

    return _buildGirviTemplatePdfBytes(
      draft: draft.copyWith(mode: GirviReceiptMode.release),
      templateId: selectedTemplateId,
    );
  }

  Future<void> _previewGirviReleaseDocumentForLoan(int loanId) async {
    try {
      final templateId = await _selectGirviDocumentTemplate(
        title: 'Select Girvi PDF Design',
        actionLabel: 'Use Design',
      );
      if (!mounted || templateId == null) return;
      await showGirviPdfPreview(
        context: context,
        loadPdf: () async =>
            await _buildGirviReleaseDocumentPdfForLoan(
              loanId,
              templateId: templateId,
            ) ??
            (throw StateError('Girvi release document could not be loaded.')),
        title: 'Girvi Release Document',
        subtitle: 'Loan $loanId',
        fileName: _girviReleaseDocumentFileName(loanId),
        allowPrinting: true,
        allowSharing: true,
      );
    } catch (_) {
      if (mounted) _showInfoFeedback('Girvi document could not be opened.');
    }
  }

  Future<void> _printGirviReleaseDocumentForLoan(int loanId) async {
    try {
      final bytes = await _buildGirviReleaseDocumentPdfForLoan(loanId);
      if (!mounted) return;
      if (bytes == null) return;

      final fileName = _girviReleaseDocumentFileName(loanId);
      final result = await const LotusPdfPrintDispatcher().dispatch(
        context: context,
        bytes: bytes,
        documentName: fileName,
        outputFileName: fileName,
        printerPickerTitle: 'Select Girvi Document Printer',
        virtualSaveDialogTitle: 'Save Girvi Print Output As',
      );
      if (!mounted) return;
      if (!result.completed && result != LotusPdfPrintResult.cancelled) {
        _showInfoFeedback('Girvi document could not be printed.');
      }
    } catch (_) {
      if (mounted) _showInfoFeedback('Girvi document could not be printed.');
    }
  }

  Future<void> _saveGirviReleaseDocumentForLoan(int loanId) async {
    try {
      final bytes = await _buildGirviReleaseDocumentPdfForLoan(loanId);
      if (!mounted) return;
      if (bytes == null) return;

      final selectedPath = await FilePicker.platform.saveFile(
        dialogTitle: 'Export Girvi Document PDF',
        fileName: _girviReleaseDocumentFileName(loanId),
        type: FileType.custom,
        allowedExtensions: const ['pdf'],
        lockParentWindow: true,
      );
      if (selectedPath == null) return;

      final outputPath = _ensurePdfExtension(selectedPath);
      final file = File(outputPath);
      final parentDir = file.parent;
      if (!await parentDir.exists()) {
        await parentDir.create(recursive: true);
      }

      await file.writeAsBytes(bytes, flush: true);
      if (mounted) {
        AppFeedback.success(
          context,
          message: 'Girvi document PDF saved successfully.',
        );
      }
    } catch (_) {
      if (mounted) _showInfoFeedback('Girvi document could not be saved.');
    }
  }

  String _girviReleaseDocumentFileName(int loanId) {
    return 'girvi_release_$loanId.pdf';
  }

  String _ensurePdfExtension(String path) {
    return path.toLowerCase().endsWith('.pdf') ? path : '$path.pdf';
  }

  Future<Uint8List?> _buildGirviTemplatePdfBytes({
    required GirviInvoiceDraft draft,
    required String templateId,
  }) async {
    final controller = GirviInvoiceHubController(
      draft: draft,
      onFinalize: () async => true,
    );
    try {
      await controller.generatePreview();
      await controller.switchTemplate(templateId);
      return controller.pdfBytes;
    } finally {
      controller.dispose();
    }
  }

  Future<String?> _selectGirviDocumentTemplate({
    required String title,
    required String actionLabel,
  }) async {
    final templates = PrintTemplateRegistry.forDocument(
      PrintTemplateDocumentType.girviReceipt,
    );
    String initialTemplateId;
    try {
      initialTemplateId =
          await PrintTemplateRepository().loadDefaultForDocument(
        PrintTemplateDocumentType.girviReceipt,
      );
    } catch (_) {
      initialTemplateId = PrintTemplateRegistry.defaultTemplateId;
    }
    if (!mounted) return null;
    return showDialog<String>(
      context: context,
      builder: (dialogContext) {
        var selectedTemplateId = initialTemplateId;
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: GirviColors.cardBg,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
              contentPadding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
              actionsPadding: const EdgeInsets.fromLTRB(20, 4, 20, 18),
              title: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: GirviColors.brandGold.withValues(alpha: 0.13),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.auto_awesome_motion_rounded,
                      color: GirviColors.brandGold,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: GoogleFonts.manrope(
                        color: GirviColors.textDark,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ),
              content: SizedBox(
                width: 520,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Choose the same Girvi invoice design used in the invoice hub.',
                      style: GoogleFonts.inter(
                        color: GirviColors.textBody,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final template in templates) ...[
                      _GirviDocumentTemplateTile(
                        template: template,
                        selected: template.id == selectedTemplateId,
                        onTap: () => setDialogState(
                          () => selectedTemplateId = template.id,
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(
                    'Cancel',
                    style: GoogleFonts.inter(
                      color: GirviColors.textMuted,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  onPressed: () =>
                      Navigator.of(dialogContext).pop(selectedTemplateId),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: GirviColors.success,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: Text(
                    actionLabel,
                    style: GoogleFonts.inter(fontWeight: FontWeight.w900),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
