part of 'gst_report_screen.dart';

List<GstReportExportMenuItem> _exportItemsFor(
  GstFilingSegment? segment,
  GstReportSnapshot? rawSnapshot,
  GstReportSnapshot? segmentSnapshot,
) {
  if (rawSnapshot == null || segmentSnapshot == null) return const [];

  switch (segment) {
    case GstFilingSegment.b2b:
      return _b2bExportItems(segmentSnapshot);
    case GstFilingSegment.b2c:
      return _b2cExportItems(segmentSnapshot);
    case null:
      return _completeExportItems(rawSnapshot);
  }
}

List<GstReportExportMenuItem> _completeExportItems(
  GstReportSnapshot snapshot,
) {
  final filing = Gstr1FilingSnapshot.fromReport(snapshot);
  final items = <GstReportExportMenuItem>[];

  if (_hasPortalUploadDocuments(snapshot, null)) {
    items.add(
      const GstReportExportMenuItem(
        action: GstReportExportAction.portalUtilityPackZip,
        label: 'GSTR-1 Upload CSV Pack',
        subtitle: 'Only non-empty official Offline Tool section files',
        section: 'GST Portal Upload',
        icon: Icons.folder_zip_outlined,
        primary: true,
      ),
    );
  }
  if (filing.b2bInvoices.isNotEmpty) {
    items.add(
      const GstReportExportMenuItem(
        action: GstReportExportAction.gstr1B2bCsv,
        label: 'GSTR-1 B2B Invoice CSV',
        subtitle: 'Registered customer invoices for IFF/GSTR-1',
        section: 'GSTR-1 Section CSV',
        icon: Icons.business_center_outlined,
      ),
    );
  }
  if (filing.b2cLargeInvoices.isNotEmpty) {
    items.add(
      const GstReportExportMenuItem(
        action: GstReportExportAction.gstr1B2clCsv,
        label: 'GSTR-1 B2CL CSV',
        subtitle: 'Large interstate B2C invoices only',
        section: 'GSTR-1 Section CSV',
        icon: Icons.storefront_outlined,
      ),
    );
  }
  if (filing.b2cSmallSummary.isNotEmpty) {
    items.add(
      const GstReportExportMenuItem(
        action: GstReportExportAction.gstr1B2csCsv,
        label: 'GSTR-1 B2CS CSV',
        subtitle: 'Small B2C consolidated summary only',
        section: 'GSTR-1 Section CSV',
        icon: Icons.storefront_outlined,
      ),
    );
  }
  if (filing.hsnB2bSummary.isNotEmpty) {
    items.add(
      const GstReportExportMenuItem(
        action: GstReportExportAction.gstr1HsnB2bCsv,
        label: 'HSN Table 12 B2B CSV',
        subtitle: 'HSN summary for registered customer sales',
        section: 'GSTR-1 Section CSV',
        icon: Icons.grid_view_outlined,
      ),
    );
  }
  if (filing.hsnB2cSummary.isNotEmpty) {
    items.add(
      const GstReportExportMenuItem(
        action: GstReportExportAction.gstr1HsnB2cCsv,
        label: 'HSN Table 12 B2C CSV',
        subtitle: 'HSN summary for retail customer sales',
        section: 'GSTR-1 Section CSV',
        icon: Icons.grid_on_outlined,
      ),
    );
  }
  if (filing.documentSummary.isNotEmpty) {
    items.add(
      const GstReportExportMenuItem(
        action: GstReportExportAction.gstr1DocumentsCsv,
        label: 'Document Summary CSV',
        subtitle: 'Table 13 invoice series count for the return',
        section: 'GSTR-1 Section CSV',
        icon: Icons.receipt_long_outlined,
      ),
    );
  }

  items.addAll(
    const [
      GstReportExportMenuItem(
        action: GstReportExportAction.gstr3bCsv,
        label: 'GSTR-3B Entry Reference CSV',
        subtitle: 'Manual portal values; this is not an upload file',
        section: 'GSTR-3B Manual Entry',
        icon: Icons.summarize_outlined,
      ),
      GstReportExportMenuItem(
        action: GstReportExportAction.summaryPdf,
        label: 'GST Summary PDF',
        subtitle: 'Readable filing review for records',
        section: 'Audit / Review',
        icon: Icons.picture_as_pdf_outlined,
      ),
      GstReportExportMenuItem(
        action: GstReportExportAction.gstr1Csv,
        label: 'GSTR-1 Review CSV',
        subtitle: 'Complete outward supply working sheet',
        section: 'Audit / Review',
        icon: Icons.table_chart_outlined,
      ),
      GstReportExportMenuItem(
        action: GstReportExportAction.hsnCsv,
        label: 'Complete HSN Working CSV',
        subtitle: 'Internal B2B and B2C HSN register',
        section: 'Audit / Review',
        icon: Icons.grid_on_outlined,
      ),
      GstReportExportMenuItem(
        action: GstReportExportAction.hsnPdf,
        label: 'Complete HSN Working PDF',
        subtitle: 'Printable HSN register for records',
        section: 'Audit / Review',
        icon: Icons.picture_as_pdf_outlined,
      ),
      GstReportExportMenuItem(
        action: GstReportExportAction.invoiceLedgerCsv,
        label: 'GST Invoice Ledger CSV',
        subtitle: 'Invoice-wise GST breakup and audit reference',
        section: 'Audit / Review',
        icon: Icons.receipt_long_outlined,
      ),
      GstReportExportMenuItem(
        action: GstReportExportAction.invoiceLedgerPdf,
        label: 'GST Invoice Ledger PDF',
        subtitle: 'Printable invoice-wise GST ledger',
        section: 'Audit / Review',
        icon: Icons.picture_as_pdf_outlined,
      ),
    ],
  );
  return items;
}

List<GstReportExportMenuItem> _b2bExportItems(
  GstReportSnapshot snapshot,
) {
  final filing = Gstr1FilingSnapshot.fromReport(snapshot);
  final items = <GstReportExportMenuItem>[];
  if (_hasPortalUploadDocuments(snapshot, GstFilingSegment.b2b)) {
    items.add(
      const GstReportExportMenuItem(
        action: GstReportExportAction.b2bPortalUtilityPackZip,
        label: 'B2B Upload CSV Pack',
        subtitle: 'Official B2B and HSN B2B section files only',
        section: 'GST Portal Upload',
        icon: Icons.folder_zip_outlined,
        primary: true,
      ),
    );
  }
  if (filing.b2bInvoices.isNotEmpty) {
    items.add(
      const GstReportExportMenuItem(
        action: GstReportExportAction.gstr1B2bCsv,
        label: 'GSTR-1 B2B Invoice CSV',
        subtitle: 'Registered customer invoices for IFF/GSTR-1',
        section: 'B2B Section CSV',
        icon: Icons.business_center_outlined,
      ),
    );
  }
  if (filing.hsnB2bSummary.isNotEmpty) {
    items.add(
      const GstReportExportMenuItem(
        action: GstReportExportAction.gstr1HsnB2bCsv,
        label: 'HSN Table 12 B2B CSV',
        subtitle: 'HSN summary for registered customer sales',
        section: 'B2B Section CSV',
        icon: Icons.grid_view_outlined,
      ),
    );
  }
  return items;
}

List<GstReportExportMenuItem> _b2cExportItems(
  GstReportSnapshot snapshot,
) {
  final filing = Gstr1FilingSnapshot.fromReport(snapshot);
  final items = <GstReportExportMenuItem>[];
  if (_hasPortalUploadDocuments(snapshot, GstFilingSegment.b2c)) {
    items.add(
      const GstReportExportMenuItem(
        action: GstReportExportAction.b2cPortalUtilityPackZip,
        label: 'B2C Upload CSV Pack',
        subtitle: 'Official B2CL/B2CS and HSN B2C section files only',
        section: 'GST Portal Upload',
        icon: Icons.folder_zip_outlined,
        primary: true,
      ),
    );
  }
  if (filing.b2cLargeInvoices.isNotEmpty) {
    items.add(
      const GstReportExportMenuItem(
        action: GstReportExportAction.gstr1B2clCsv,
        label: 'GSTR-1 B2CL CSV',
        subtitle: 'Large interstate B2C invoices only',
        section: 'B2C Section CSV',
        icon: Icons.storefront_outlined,
      ),
    );
  }
  if (filing.b2cSmallSummary.isNotEmpty) {
    items.add(
      const GstReportExportMenuItem(
        action: GstReportExportAction.gstr1B2csCsv,
        label: 'GSTR-1 B2CS CSV',
        subtitle: 'Small B2C consolidated summary only',
        section: 'B2C Section CSV',
        icon: Icons.storefront_outlined,
      ),
    );
  }
  if (filing.hsnB2cSummary.isNotEmpty) {
    items.add(
      const GstReportExportMenuItem(
        action: GstReportExportAction.gstr1HsnB2cCsv,
        label: 'HSN Table 12 B2C CSV',
        subtitle: 'HSN summary for retail customer sales',
        section: 'B2C Section CSV',
        icon: Icons.grid_on_outlined,
      ),
    );
  }
  return items;
}

bool _usesFullPeriodSnapshot(GstReportExportAction action) {
  return switch (action) {
    GstReportExportAction.portalUtilityPackZip ||
    GstReportExportAction.filingGuidePdf ||
    GstReportExportAction.gstr1DocumentsCsv ||
    GstReportExportAction.gstr3bCsv ||
    GstReportExportAction.summaryPdf ||
    GstReportExportAction.gstr1Csv ||
    GstReportExportAction.hsnCsv ||
    GstReportExportAction.hsnPdf ||
    GstReportExportAction.invoiceLedgerCsv ||
    GstReportExportAction.invoiceLedgerPdf =>
      true,
    GstReportExportAction.b2bPortalUtilityPackZip ||
    GstReportExportAction.b2cPortalUtilityPackZip ||
    GstReportExportAction.gstr1B2bCsv ||
    GstReportExportAction.gstr1B2clCsv ||
    GstReportExportAction.gstr1B2csCsv ||
    GstReportExportAction.gstr1HsnB2bCsv ||
    GstReportExportAction.gstr1HsnB2cCsv =>
      false,
  };
}

bool _hasPortalUploadDocuments(
  GstReportSnapshot snapshot,
  GstFilingSegment? segment,
) {
  return GstReportPortalPackBuilder.documents(
    snapshot,
    segment: segment,
  ).isNotEmpty;
}

extension _GstReportExport on _GstReportScreenState {
  Future<void> _handleExportSelected(GstReportExportAction action) async {
    final rawSnapshot = _controller.snapshot;
    if (rawSnapshot == null) return;
    final snapshot = _usesFullPeriodSnapshot(action) || widget.segment == null
        ? rawSnapshot
        : GstReportSegmentProjector.project(rawSnapshot, widget.segment!);

    try {
      final path = await GstReportExportService.export(snapshot, action);
      if (!mounted || path == null) return;
      AppFeedback.show(
        context,
        type: AppFeedbackType.success,
        message: 'GST report exported successfully.',
      );
    } catch (_) {
      if (!mounted) return;
      AppFeedback.show(
        context,
        type: AppFeedbackType.error,
        message: 'Unable to export GST report.',
      );
    }
  }

  GstReportSnapshot? get _segmentExportSnapshot {
    final rawSnapshot = _controller.snapshot;
    if (rawSnapshot == null) return null;
    if (widget.segment == null) return rawSnapshot;
    return GstReportSegmentProjector.project(rawSnapshot, widget.segment!);
  }

  Future<void> _confirmSegmentCompletion(
    GstFilingSegment segment,
    GstReportSnapshot snapshot,
  ) async {
    if (!_controller.canCompleteSelectedPeriod) return;
    final confirmed = await GstFilingCompletionDialog.show(
      context: context,
      segment: segment,
      snapshot: snapshot,
      filing: GstFilingPeriod.fromMonth(_controller.period.month),
    );
    if (!confirmed || !mounted) return;
    await _controller.completeSegmentFiling(segment);
  }
}
