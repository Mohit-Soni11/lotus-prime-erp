import 'package:flutter/material.dart';

import '../../../../../core/feedback/app_feedback.dart';
import '../../application/gst_report_controller.dart';
import '../../application/gst_report_segment_projector.dart';
import '../../domain/gst_filing_period.dart';
import '../../domain/gstr1_filing_models.dart';
import '../../domain/gst_report_models.dart';
import '../exports/gst_report_export_service.dart';
import '../exports/gst_report_portal_pack_builder.dart';
import '../gst_report_formatters.dart';
import '../theme/gst_report_theme.dart';
import '../widgets/gst_filing_completion_dialog.dart';
import '../widgets/gst_report_app_bar.dart';
import '../widgets/gst_report_navigation_tabs.dart';
import '../widgets/gst_report_period_selector.dart';
import '../widgets/gst_report_workspace.dart';
part 'gst_report_export.dart';
part 'gst_report_period_controls.dart';

class GstReportScreen extends StatefulWidget {
  const GstReportScreen({
    super.key,
    this.onBack,
    this.segment,
    this.initialPeriod,
    this.initialTab = GstReportTab.dashboard,
  });

  final VoidCallback? onBack;
  final GstFilingSegment? segment;
  final GstReportPeriod? initialPeriod;
  final GstReportTab initialTab;

  @override
  State<GstReportScreen> createState() => _GstReportScreenState();
}

class _GstReportScreenState extends State<GstReportScreen> {
  late final GstReportController _controller;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller = GstReportController(
      initialPeriod: widget.initialPeriod,
      initialTab: widget.initialTab,
    );
    _controller.addListener(_handleControllerChanged);
  }

  @override
  void dispose() {
    _controller.removeListener(_handleControllerChanged);
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleControllerChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final rawExportSnapshot = _controller.snapshot;
    final segmentExportSnapshot = _segmentExportSnapshot;

    return Theme(
      data: GstReportStyles.theme,
      child: Scaffold(
        backgroundColor: GstReportColors.bodyBg,
        appBar: GstReportAppBar(
          onBack: widget.onBack ?? () => Navigator.of(context).pop(),
          onExportSelected: _handleExportSelected,
          exportItems: _exportItemsFor(
            widget.segment,
            rawExportSnapshot,
            segmentExportSnapshot,
          ),
          isLoading: _controller.isLoading,
        ),
        body: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) {
            final rawSnapshot = _controller.snapshot;

            if (_controller.isLoading && rawSnapshot == null) {
              return const _LoadingState();
            }

            if (_controller.errorMessage != null && rawSnapshot == null) {
              return _ErrorState(
                message: _controller.errorMessage!,
                onRetry: _controller.load,
              );
            }

            if (rawSnapshot == null) {
              return const _EmptyState();
            }

            final snapshot = widget.segment == null
                ? rawSnapshot
                : GstReportSegmentProjector.project(
                    rawSnapshot,
                    widget.segment!,
                  );

            return Scrollbar(
              controller: _scrollController,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 34),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1880),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_controller.errorMessage != null) ...[
                          _InlineWarning(message: _controller.errorMessage!),
                          const SizedBox(height: 12),
                        ],
                        _GstReportPageHeader(segment: widget.segment),
                        if (widget.segment != null) ...[
                          const SizedBox(height: 12),
                          _SegmentFilingControlBar(
                            segment: widget.segment!,
                            snapshot: snapshot,
                            controller: _controller,
                            onComplete: () => _confirmSegmentCompletion(
                              widget.segment!,
                              snapshot,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        GstReportPeriodSelector(controller: _controller),
                        const SizedBox(height: 14),
                        GstReportNavigationTabs(
                          selectedTab: _controller.selectedTab,
                          onTabSelected: _controller.selectTab,
                        ),
                        const SizedBox(height: 18),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 180),
                          child: GstReportWorkspace(
                            key: ValueKey(
                              '${_controller.period.startDate.toIso8601String()}-${_controller.selectedTab.name}',
                            ),
                            controller: _controller,
                            snapshot: snapshot,
                            segment: widget.segment,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
