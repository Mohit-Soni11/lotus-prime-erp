import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pdf/pdf.dart';
import 'package:printing/printing.dart';

import '../../../constants/app_routes.dart';
import '../../../features/print_templates/application/print_template_preview_pdf_service.dart';
import '../../../features/print_templates/data/print_template_repository.dart';
import '../../../features/print_templates/domain/print_template_registry.dart';
import '../../../features/settings/billing_setup/shop_info/data/shop_print_information_repository.dart';
import '../../../features/settings/billing_setup/shop_info/domain/shop_print_information.dart';
import '../../shared/lotus_module_app_bar.dart';

part 'widgets/print_template_tokens.dart';
part 'widgets/print_template_overview.dart';
part 'widgets/print_template_card.dart';
part 'widgets/print_template_thumbnail.dart';
part 'widgets/print_template_preview_dialog.dart';
part 'widgets/print_template_feedback.dart';

class PrintTemplatesScreen extends StatefulWidget {
  const PrintTemplatesScreen({super.key, this.repository});

  final PrintTemplateRepository? repository;

  @override
  State<PrintTemplatesScreen> createState() => _PrintTemplatesScreenState();
}

class _PrintTemplatesScreenState extends State<PrintTemplatesScreen> {
  late final PrintTemplateRepository _repository =
      widget.repository ?? PrintTemplateRepository();
  final ShopPrintInformationRepository _shopPrintRepository =
      ShopPrintInformationRepository();
  final PrintTemplatePreviewPdfService _previewService =
      PrintTemplatePreviewPdfService();
  bool _isApplying = false;
  bool _isLoadingDefault = true;
  String? _selectedDefaultId;
  String? _notice;
  bool _noticeError = false;

  @override
  void initState() {
    super.initState();
    _loadDefault();
  }

  Future<void> _loadDefault() async {
    try {
      final selected = await _repository.loadSharedDefaultTemplateId();
      if (!mounted) return;
      setState(() {
        _selectedDefaultId = selected;
        _isLoadingDefault = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingDefault = false;
        _notice = 'Current print settings could not be loaded.';
        _noticeError = true;
      });
    }
  }

  Future<void> _applyDefault(PrintTemplateDefinition template) async {
    if (_isApplying) return;
    setState(() {
      _isApplying = true;
      _notice = null;
    });
    try {
      await _repository.applyDefaultTemplate(templateId: template.id);
      final saved = await _repository.loadSharedDefaultTemplateId();
      if (saved != template.id) {
        throw StateError('Default print template could not be verified.');
      }
      if (!mounted) return;
      setState(() {
        _selectedDefaultId = saved;
        _noticeError = false;
        _notice =
            '${template.shortName} is now the default for new A4 billing and print documents.';
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _noticeError = true;
        _notice = error.toString().replaceFirst('Bad state: ', '');
      });
      await _loadDefault();
    } finally {
      if (mounted) setState(() => _isApplying = false);
    }
  }

  Future<void> _showTemplatePreview(PrintTemplateDefinition template) {
    return showDialog<void>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (context) => _TemplatePreviewDialog(
        template: template,
        previewService: _previewService,
        shopProfileFuture: _shopPrintRepository.loadDocumentProfile(),
      ),
    );
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(RoutePaths.settings);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _PrintTemplateTokens.canvas,
      appBar: LotusModuleAppBar(
        onBack: _goBack,
        icon: Icons.print_rounded,
        title: 'PRINT TEMPLATES',
      ),
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 32),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (_notice != null) ...[
                      _NoticeBanner(message: _notice!, isError: _noticeError),
                      const SizedBox(height: 16),
                    ],
                    _OverviewPanel(
                      templateCount: PrintTemplateRegistry.templates.length,
                      defaultTemplate: _isLoadingDefault
                          ? 'Loading…'
                          : _selectedDefaultId == null
                              ? 'Module-specific'
                              : PrintTemplateRegistry.byId(_selectedDefaultId!)
                                  .shortName,
                    ),
                    const SizedBox(height: 22),
                    const Text('AVAILABLE A4 FORMATS',
                        style: _PrintTemplateTokens.sectionLabel),
                    const SizedBox(height: 12),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.maxWidth;
                        final columns = width >= 1320
                            ? 3
                            : width >= 740
                                ? 2
                                : 1;
                        const gap = 14.0;
                        final cardWidth =
                            (width - gap * (columns - 1)) / columns;
                        return Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (final template
                                in PrintTemplateRegistry.templates)
                              SizedBox(
                                width: cardWidth,
                                child: _TemplateCard(
                                  template: template,
                                  isApplying: _isApplying,
                                  isSelected: _selectedDefaultId == template.id,
                                  onView: () => _showTemplatePreview(template),
                                  onApply: () => _applyDefault(template),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
