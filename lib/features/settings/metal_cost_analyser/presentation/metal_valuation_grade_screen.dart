import 'package:lotus_erp/theme/workspace_motion.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:lotus_erp/constants/app_routes.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/application/metal_valuation_grade_controller.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/domain/metal_valuation_grade_models.dart';
import 'package:lotus_erp/features/settings/metal_cost_analyser/domain/metal_valuation_models.dart';

import 'widgets/metal_valuation_app_bar.dart';
import 'widgets/metal_valuation_tables.dart';
import 'widgets/metal_valuation_tokens.dart';
import 'widgets/silver_item_movement_grid.dart';
part 'grades/grade_grid.dart';
part 'grades/grade_detail.dart';
part 'grades/grade_metrics.dart';

class MetalValuationGradeScreen extends StatefulWidget {
  final String metalType;
  final VoidCallback? onBack;

  const MetalValuationGradeScreen({
    super.key,
    required this.metalType,
    this.onBack,
  });

  @override
  State<MetalValuationGradeScreen> createState() =>
      _MetalValuationGradeScreenState();
}

class _MetalValuationGradeScreenState extends State<MetalValuationGradeScreen> {
  late final MetalValuationGradeController _controller;

  @override
  void initState() {
    super.initState();
    _controller = MetalValuationGradeController(metalType: widget.metalType)
      ..startLiveRefresh()
      ..load();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metalLabel = titleCase(widget.metalType);
    final isSilver = metalLabel.toLowerCase() == 'silver';
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: MetalValuationColors.canvas,
          appBar: MetalValuationAppBar(
            title: isSilver
                ? 'SILVER ITEM MOVEMENT'
                : '${metalLabel.toUpperCase()} MOVEMENT GRADES',
            onBack: widget.onBack ?? () => Navigator.maybePop(context),
          ),
          body: Stack(
            children: [
              _GradeBody(
                metalLabel: metalLabel,
                snapshot: _controller.snapshot,
                batchesForGrade: _controller.batchesForGrade,
                hasError: _controller.hasError,
                errorMessage: _controller.errorMessage,
                onRetry: _controller.refresh,
              ),
              if (_controller.isLoading)
                Positioned.fill(
                  child: IgnorePointer(
                    child: Container(
                      color:
                          MetalValuationColors.canvas.withValues(alpha: 0.34),
                      alignment: Alignment.topCenter,
                      padding: const EdgeInsets.only(top: 18),
                      child: const CircularProgressIndicator(
                        color: MetalValuationColors.goldDark,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _GradeBody extends StatelessWidget {
  final String metalLabel;
  final MetalValuationGradeSnapshot snapshot;
  final List<BatchValuationRow> Function(String gradeLabel) batchesForGrade;
  final bool hasError;
  final String? errorMessage;
  final VoidCallback onRetry;

  const _GradeBody({
    required this.metalLabel,
    required this.snapshot,
    required this.batchesForGrade,
    required this.hasError,
    required this.errorMessage,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final isSilver = metalLabel.toLowerCase() == 'silver';
    if (hasError) {
      return Center(
        child: _MessagePanel(
          icon: Icons.error_outline_rounded,
          title: isSilver
              ? 'Unable To Load $metalLabel Items'
              : 'Unable To Load $metalLabel Grades',
          message: errorMessage ?? 'Refresh the valuation desk and try again.',
          action: FilledButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Refresh'),
          ),
        ),
      );
    }

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
            child: _GradeHero(metalLabel: metalLabel, snapshot: snapshot),
          ),
        ),
        if (snapshot.grades.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: _MessagePanel(
                icon: Icons.layers_clear_rounded,
                title: isSilver
                    ? 'No $metalLabel Item Movement Found'
                    : 'No $metalLabel Movement Found',
                message: isSilver
                    ? 'Add silver stock or create sales bills. Item-wise valuation cards will appear automatically.'
                    : 'Add stock or create sales bills. Grade-wise valuation cards will appear automatically.',
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 32),
            sliver: SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _GradeGrid(
                    metalLabel: metalLabel,
                    grades: snapshot.grades,
                    batchesForGrade: batchesForGrade,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _GradeHero extends StatelessWidget {
  final String metalLabel;
  final MetalValuationGradeSnapshot snapshot;

  const _GradeHero({
    required this.metalLabel,
    required this.snapshot,
  });

  @override
  Widget build(BuildContext context) {
    final tone = _GradeTone.forMetal(metalLabel);
    final isSilver = metalLabel.toLowerCase() == 'silver';
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: tone.gradient,
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: tone.accent.withValues(alpha: 0.18),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 900;
          final metrics = isSilver
              ? [
                  _HeroMetricData('Items', '${snapshot.gradeCount}'),
                  _HeroMetricData(
                    'Available Wt',
                    formatGram(snapshot.availableNetWeight),
                  ),
                  _HeroMetricData(
                    'Sold Wt',
                    formatGram(snapshot.soldNetWeight),
                  ),
                  _HeroMetricData(
                    'Available Cost',
                    formatMoney(snapshot.availableCost),
                  ),
                ]
              : [
                  _HeroMetricData('Groups', '${snapshot.gradeCount}'),
                  _HeroMetricData(
                    'Available Wt',
                    formatGram(snapshot.availableNetWeight),
                  ),
                  _HeroMetricData(
                      'Sold Wt', formatGram(snapshot.soldNetWeight)),
                  _HeroMetricData(
                    'Margin',
                    formatPercent(snapshot.marginPercent),
                  ),
                ];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  MetalValuationMetalImage(
                    metalType: metalLabel,
                    borderColor: Colors.white,
                    fallbackColor: tone.accent,
                    size: 56,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isSilver
                              ? '$metalLabel Movement Items'
                              : '$metalLabel Movement Grades',
                          style: MetalValuationText.sectionTitle.copyWith(
                            color: tone.text,
                            fontSize: 26,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          isSilver
                              ? 'Sold and live valuation grouped by silver item movement.'
                              : 'Sold and live valuation grouped by purity grade movement.',
                          style: MetalValuationText.body.copyWith(
                            color: tone.text.withValues(alpha: 0.82),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final metric in metrics)
                    SizedBox(
                      width: compact
                          ? (constraints.maxWidth - 10) / 2
                          : (constraints.maxWidth - 30) / 4,
                      child: _HeroMetric(metric: metric, tone: tone),
                    ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
