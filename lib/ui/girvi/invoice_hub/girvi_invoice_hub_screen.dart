import 'package:lotus_erp/core/feedback/app_notice.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:printing/printing.dart';

import '../../../core/pdf/lotus_pdf_page_counter.dart';
import '../../../core/printing/lotus_pdf_print_dispatcher.dart';
import '../../../features/print_templates/domain/print_template_registry.dart';
import '../../../features/settings/billing_setup/shop_info/domain/shop_print_information.dart';
import '../../../features/settings/billing_setup/shop_info/presentation/widgets/shop_print_information_widgets.dart';
import '../../../logic/girvi/girvi_invoice_hub_controller.dart';
import '../../../logic/girvi/girvi_invoice_pdf_service.dart';
import '../../../models/girvi/girvi_invoice_draft.dart';
import '../../../models/setting/billing_setup/girvi_billing_model.dart';
import '../../../theme/girvi/girvi_theme.dart';
import 'package:lotus_erp/core/feedback/app_feedback.dart';

part 'parts/girvi_invoice_hub_actions.dart';
part 'parts/girvi_invoice_hub_control_widgets.dart';
part 'parts/girvi_invoice_hub_controls.dart';
part 'parts/girvi_invoice_hub_header.dart';
part 'parts/girvi_invoice_display_drawer.dart';
part 'parts/girvi_invoice_display_options.dart';
part 'parts/girvi_invoice_setup_card.dart';
part 'parts/girvi_invoice_template_picker.dart';
part 'parts/girvi_shop_print_profile_drawer.dart';
part 'parts/girvi_invoice_hub_preview.dart';
part 'parts/girvi_invoice_hub_print_settings.dart';
part 'parts/girvi_invoice_hub_control_print_settings.dart';

enum GirviInvoiceHubResult { saved, printed, savedPrintOutput }

class GirviInvoiceHubScreen extends StatefulWidget {
  const GirviInvoiceHubScreen({
    super.key,
    required this.draft,
    required this.onFinalize,
    this.finalizedLoanIdResolver,
  });

  final GirviInvoiceDraft draft;
  final Future<bool> Function() onFinalize;
  final Future<int?> Function()? finalizedLoanIdResolver;

  static Future<GirviInvoiceHubResult?> push(
    BuildContext context, {
    required GirviInvoiceDraft draft,
    required Future<bool> Function() onFinalize,
    Future<int?> Function()? finalizedLoanIdResolver,
  }) {
    return Navigator.of(context).push<GirviInvoiceHubResult>(
      PageRouteBuilder(
        pageBuilder: (_, animation, __) => GirviInvoiceHubScreen(
          draft: draft,
          onFinalize: onFinalize,
          finalizedLoanIdResolver: finalizedLoanIdResolver,
        ),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 280),
      ),
    );
  }

  @override
  State<GirviInvoiceHubScreen> createState() => _GirviInvoiceHubScreenState();
}

class _GirviInvoiceHubScreenState extends State<GirviInvoiceHubScreen> {
  late final GirviInvoiceHubController _controller;
  bool _exported = false;
  bool _isPrintingInvoice = false;

  @override
  void initState() {
    super.initState();
    _controller = GirviInvoiceHubController(
      draft: widget.draft,
      onFinalize: widget.onFinalize,
      finalizedLoanIdResolver: widget.finalizedLoanIdResolver,
    )..addListener(_onControllerChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.generatePreview();
    });
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  void _markExported() {
    if (mounted) setState(() => _exported = true);
  }

  void _setPrintingInvoice(bool value) {
    if (mounted) setState(() => _isPrintingInvoice = value);
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onControllerChanged)
      ..dispose();
    super.dispose();
  }

  void _closeHub() {
    if (_controller.isFinalized && !_controller.isIssuedPdfSaved) {
      _showMessage(
        'Ticket saved, but its invoice PDF is pending. Free storage if needed, then retry Print or Save & Close.',
        error: true,
      );
      return;
    }
    Navigator.of(context).pop(
      _controller.isIssuedPdfSaved ? GirviInvoiceHubResult.saved : null,
    );
  }

  void _showMessage(String message, {bool error = false}) {
    AppFeedback.show(
      context,
      type: error ? AppFeedbackType.error : AppFeedbackType.success,
      message: message,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: GirviColors.bodyBg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth < 900) {
              return Column(
                children: [
                  _buildCompactHeader(),
                  Expanded(child: _buildRightPreviewPanel()),
                  SizedBox(
                    height: 290,
                    child: _buildControlPanel(compact: true),
                  ),
                ],
              );
            }
            return Row(
              children: [
                SizedBox(
                  width: 430,
                  child: _buildControlPanel(),
                ),
                Expanded(child: _buildRightPreviewPanel()),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildControlPanel({bool compact = false}) {
    return Container(
      decoration: const BoxDecoration(
        color: GirviColors.shellBg,
        boxShadow: [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 16,
            offset: Offset(2, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          if (!compact) _buildHubHeader(),
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(compact ? 14 : 22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_controller.isFinalized) ...[
                    Text(
                      _controller.isIssuedPdfSaved
                          ? 'ISSUED PDF SAVED'
                          : 'TICKET SAVED · PDF PENDING',
                      style: TextStyle(
                        color: _controller.isIssuedPdfSaved
                            ? GirviColors.success
                            : GirviColors.warning,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _controller.isIssuedPdfSaved
                          ? 'Print, share and export now use this saved invoice.'
                          : 'Retry an invoice action to finish saving the PDF.',
                      style: const TextStyle(
                        color: GirviColors.shellTextTitle,
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  Opacity(
                    opacity: _controller.isFinalized ? 0.55 : 1,
                    child: AbsorbPointer(
                      absorbing: _controller.isFinalized,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildFormatSelector(),
                          const SizedBox(height: 20),
                          _buildTemplateSelector(),
                          const SizedBox(height: 20),
                          _buildInvoiceSetupCard(),
                          const SizedBox(height: 20),
                          _buildPrintOptions(),
                        ],
                      ),
                    ),
                  ),
                  if (_controller.errorMessage != null) ...[
                    const SizedBox(height: 14),
                    _buildErrorNotice(_controller.errorMessage!),
                  ],
                ],
              ),
            ),
          ),
          _buildActionFooter(compact: compact),
        ],
      ),
    );
  }
}
