import 'package:lotus_erp/core/feedback/app_notice.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import 'package:lotus_erp/core/pdf/lotus_pdf_theme.dart';
import 'package:lotus_erp/features/stock/shared/application/inventory_controller.dart';
import 'package:lotus_erp/features/stock/shared/application/inventory_weight_reconciliation_service.dart';
import '../../application/inventory_grade_controller.dart';
import '../../data/repositories/inventory_grade_repository.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/stock_item/stock_enums.dart';
import 'package:lotus_erp/features/stock/shared/presentation/add_stock/stock_metal_ui.dart';
import 'package:lotus_erp/features/stock/shared/presentation/inventory/metal_hub/inventory_metal_summary_grid.dart';
import 'package:lotus_erp/theme/stock/inventory/inventory_theme.dart';

part 'app_bar/inventory_app_bar.dart';
part 'metal_grade/inventory_grade_detail_screen.dart';
part 'metal_grade/inventory_grade_item_summary_widgets.dart';
part 'metal_grade/batch_detail/inventory_batch_models.dart';
part 'metal_grade/batch_detail/inventory_batch_list_widgets.dart';
part 'metal_grade/batch_detail/inventory_batch_dossier_screen.dart';
part 'metal_grade/batch_detail/inventory_batch_dossier_widgets.dart';
part 'metal_grade/batch_detail/inventory_batch_dossier_panels.dart';
part 'metal_grade/batch_detail/inventory_batch_pdf_service.dart';
part 'metal_grade/batch_detail/inventory_batch_status_pdf_service.dart';
part 'metal_grade/batch_detail/inventory_batch_helpers.dart';
part 'metal_grade/inventory_silver_breakdown_section.dart';
part 'metal_grade/inventory_grade_summary_card.dart';
part 'metal_grade/inventory_metal_grade_models.dart';
part 'metal_grade/inventory_metal_grade_screen.dart';
part 'screen_body/inventory_body.dart';
part 'sections/inventory_detail_sections.dart';
part 'metal_grade/inventory_grade_detail_batch_filters.dart';
part 'metal_grade/inventory_grade_detail_item_summary.dart';
part 'metal_grade/batch_detail/inventory_batch_dossier_overview.dart';
part 'metal_grade/inventory_metal_grade_header.dart';
part 'metal_grade/inventory_silver_breakdown_section_companies.dart';
part 'metal_grade/inventory_grade_summary_card_availability.dart';
part 'metal_grade/batch_detail/inventory_batch_list_metrics.dart';
part 'metal_grade/batch_detail/inventory_batch_pdf_components.dart';
part 'metal_grade/inventory_grade_item_summary_quantity_units.dart';

class InventoryScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final String? initialMetalLabel;
  final String? initialBatchCode;

  const InventoryScreen({
    super.key,
    this.onBack,
    this.initialMetalLabel,
    this.initialBatchCode,
  });

  @override
  State<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends State<InventoryScreen>
    with TickerProviderStateMixin {
  static const int _sectionCount = 2;

  late final InventoryController _ctrl;
  late final List<AnimationController> _sectionAnim;
  late final List<Animation<double>> _sectionFade;
  late final List<Animation<Offset>> _sectionSlide;

  bool _openedInitialTarget = false;

  @override
  void initState() {
    super.initState();
    _ctrl = InventoryController.standard();
    _ctrl.addListener(_rebuild);

    _sectionAnim = List.generate(
      _sectionCount,
      (index) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 500),
      ),
    );
    _sectionFade = _sectionAnim
        .map((controller) => CurvedAnimation(
              parent: controller,
              curve: Curves.easeInOut,
            ))
        .toList(growable: false);
    _sectionSlide = _sectionAnim
        .map(
          (controller) => Tween<Offset>(
            begin: const Offset(0, 0.10),
            end: Offset.zero,
          ).animate(
            CurvedAnimation(parent: controller, curve: Curves.easeOutCubic),
          ),
        )
        .toList(growable: false);

    for (int index = 0; index < _sectionCount; index++) {
      Future.delayed(Duration(milliseconds: 60 + index * 90), () {
        if (!mounted) return;
        _sectionAnim[index].forward();
      });
    }

    _ctrl.loadStats();
    WidgetsBinding.instance.addPostFrameCallback((_) => _openInitialTarget());
  }

  void _openInitialTarget() {
    if (_openedInitialTarget || !mounted) return;
    final metalLabel = widget.initialMetalLabel?.trim();
    if (metalLabel == null || metalLabel.isEmpty) return;
    final metal = _stockCategoryFromSearchLabel(metalLabel);
    if (metal == StockCategory.other) return;
    _openedInitialTarget = true;
    _openMetalLedger(metal, initialBatchCode: widget.initialBatchCode);
  }

  StockCategory _stockCategoryFromSearchLabel(String value) {
    final normalized = value.trim().toLowerCase();
    for (final category in StockCategory.values) {
      if (category.label.toLowerCase() == normalized) return category;
      if (category.name.toLowerCase() == normalized) return category;
    }
    return StockCategory.other;
  }

  void _rebuild() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _ctrl
      ..removeListener(_rebuild)
      ..dispose();
    for (final controller in _sectionAnim) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _animated(int index, Widget child) {
    return FadeTransition(
      opacity: _sectionFade[index],
      child: SlideTransition(position: _sectionSlide[index], child: child),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: InvColors.bodyBg,
      appBar: _InventoryAppBar(
        onBack: widget.onBack ?? () => Navigator.of(context).maybePop(),
      ),
      body: _ctrl.isLoading && _ctrl.stats.openingCount == 0
          ? _buildLoadingState()
          : _buildBody(),
    );
  }

  void _openMetalLedger(StockCategory metal, {String? initialBatchCode}) {
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        pageBuilder: (_, animation, __) => _InventoryMetalGradeScreen(
          metal: metal,
          initialBatchCode: initialBatchCode,
        ),
        transitionsBuilder: (_, animation, __, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );
          return FadeTransition(
            opacity: curved,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.025, 0),
                end: Offset.zero,
              ).animate(curved),
              child: child,
            ),
          );
        },
      ),
    );
  }
}
