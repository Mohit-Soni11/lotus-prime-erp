// =============================================================================
// FILE        : lib/ui/settings/metal_costing/metal_costing_hub_screen.dart
// MODULE      : Metal Costing Analysis
// LAYER       : UI / Presentation
// DESCRIPTION : Level 1 â€” Metal cards (Gold, Silver, Platinum, Diamond).
//               Stock DB se dynamically purity count + profit show karta hai.
// =============================================================================

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../theme/settings/metal_costing/metal_costing_theme.dart';
import '../../../logic/setting/metal_costing/metal_costing_controller.dart';
import '../../../models/setting/metal_costing/metal_costing_model.dart';
import 'metal_cost_analyser_screen.dart';
import 'metal_costing_app_bar.dart';
import 'metal_costing_purity_screen.dart';
part 'metal_costing_hub_metal_cards.dart';

// â”€â”€ Metal meta for display â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
class _MetalMeta {
  final String key;
  final String label;
  final IconData icon;
  final Color accent;
  final Color cardBg;

  const _MetalMeta({
    required this.key,
    required this.label,
    required this.icon,
    required this.accent,
    required this.cardBg,
  });
}

const List<_MetalMeta> _metals = [
  _MetalMeta(
    key: 'Gold',
    label: 'Gold',
    icon: MetalCostingIcons.goldIcon,
    accent: MetalCostingColors.goldBrand,
    cardBg: MetalCostingColors.goldCard,
  ),
  _MetalMeta(
    key: 'Silver',
    label: 'Silver',
    icon: MetalCostingIcons.silverIcon,
    accent: MetalCostingColors.silverBrand,
    cardBg: MetalCostingColors.silverCard,
  ),
  _MetalMeta(
    key: 'Platinum',
    label: 'Platinum',
    icon: MetalCostingIcons.platinumIcon,
    accent: MetalCostingColors.platinumBrand,
    cardBg: MetalCostingColors.platinumCard,
  ),
  _MetalMeta(
    key: 'Diamond',
    label: 'Diamond',
    icon: MetalCostingIcons.diamondIcon,
    accent: MetalCostingColors.diamondBrand,
    cardBg: MetalCostingColors.diamondCard,
  ),
];

// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
// HUB SCREEN
// â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•â•
class MetalCostingHubScreen extends StatefulWidget {
  final VoidCallback? onBack;

  const MetalCostingHubScreen({super.key, this.onBack});

  @override
  State<MetalCostingHubScreen> createState() => _MetalCostingHubScreenState();
}

class _MetalCostingHubScreenState extends State<MetalCostingHubScreen> {
  late MetalCostingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = MetalCostingController();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  String _fmtAmount(double v) =>
      'â‚¹${v.abs().toStringAsFixed(0).replaceAllMapped(
            RegExp(r'(\d)(?=(\d{2})+\d$)'),
            (m) => '${m[1]},',
          )}';

  void _navigate(BuildContext context, _MetalMeta meta, MetalSummary? summary) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, animation, __) => MetalCostingPurityScreen(
          metalMeta: meta,
          summary: summary,
          controller: _ctrl,
        ),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 260),
      ),
    );
  }

  void _openCostAudit(BuildContext context) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, animation, __) => MetalCostAnalyserScreen(
          onBack: () => Navigator.maybePop(context),
        ),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        ),
        transitionDuration: const Duration(milliseconds: 260),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MetalCostingColors.bodyBg,
      appBar: MetalCostingAppBar(
        screenTitle: MetalCostingStrings.hubTitle,
        screenSubtitle: MetalCostingStrings.hubSub,
        onBack: widget.onBack ?? () => Navigator.maybePop(context),
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: _ctrl.refresh,
          color: MetalCostingColors.brandGold,
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              if (_ctrl.state == MetalCostingState.loading) {
                return const Center(
                  child: CircularProgressIndicator(
                    color: MetalCostingColors.brandGold,
                  ),
                );
              }
              if (_ctrl.state == MetalCostingState.error) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(MetalCostingIcons.warningIcon,
                          color: MetalCostingColors.danger, size: 40),
                      const SizedBox(height: 12),
                      Text('Error loading data',
                          style: MetalCostingStyles.cardTitle),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: _ctrl.refresh,
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                );
              }
              return SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: MetalCostingStyles.pagePadding,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 28),
                    Text(
                      MetalCostingStrings.selectMetal,
                      style: MetalCostingStyles.sectionLabel,
                    ),
                    const SizedBox(height: 16),
                    _buildGrid(context),
                    const SizedBox(height: 24),
                    _ValuationActionCard(
                      onTap: () => _openCostAudit(context),
                    ),
                    const SizedBox(height: 24),
                    _buildInfoBanner(),
                    const SizedBox(height: 40),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildGrid(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 700;
        if (isWide) {
          return Row(
            children: _metals.map((meta) {
              final summary = _ctrl.getSummaryByMetal(meta.key);
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: _MetalCard(
                    meta: meta,
                    summary: summary,
                    fmtAmount: _fmtAmount,
                    onTap: () => _navigate(context, meta, summary),
                  ),
                ),
              );
            }).toList(),
          );
        }
        return GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 1.0,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: _metals.map((meta) {
            final summary = _ctrl.getSummaryByMetal(meta.key);
            return _MetalCard(
              meta: meta,
              summary: summary,
              fmtAmount: _fmtAmount,
              onTap: () => _navigate(context, meta, summary),
            );
          }).toList(),
        );
      },
    );
  }

  Widget _buildInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: MetalCostingColors.goldBrand.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(MetalCostingStyles.rCard),
        border: Border.all(
          color: MetalCostingColors.goldBrand.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(MetalCostingIcons.infoIcon,
              size: 18, color: MetalCostingColors.goldBrand),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              MetalCostingStrings.infoText,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: MetalCostingColors.textBody,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
