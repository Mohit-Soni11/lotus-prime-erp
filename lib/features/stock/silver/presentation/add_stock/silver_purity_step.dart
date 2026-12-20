import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:lotus_erp/features/stock/silver/application/silver_stock_controller.dart';
import 'package:lotus_erp/theme/stock/add_stock/add_stock_silver/silver_stock_theme.dart';

part 'silver_purity_cards.dart';
part 'silver_purity_stock_widgets.dart';
part 'silver_purity_shared_models.dart';
part 'silver_purity_step_summary.dart';

class SilverPurityStep extends StatefulWidget {
  final SilverStockController ctrl;

  const SilverPurityStep({super.key, required this.ctrl});

  @override
  State<SilverPurityStep> createState() => _SilverPurityStepState();
}

class _SilverPurityStepState extends State<SilverPurityStep>
    with SingleTickerProviderStateMixin {
  late final TextEditingController _customCtrl;
  late final AnimationController _animCtrl;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  bool _showPurityBuilder = false;
  String? _customError;

  static const List<_SilverPurityOption> _presets = [
    _SilverPurityOption(
      label: '999 Fine Silver',
      value: '99.90%',
      detail: 'Coins, bullion and premium silver articles',
      icon: Icons.toll_rounded,
      accent: Color(0xFF526677),
    ),
    _SilverPurityOption(
      label: '925 Sterling Silver',
      value: '92.50%',
      detail: 'Hallmarked jewellery and premium ornaments',
      icon: Icons.verified_rounded,
      accent: Color(0xFF647D8B),
    ),
    _SilverPurityOption(
      label: '800 Premium Silver',
      value: '80.00%',
      detail: 'Pooja articles, idols and crafted stock',
      icon: Icons.auto_awesome_rounded,
      accent: Color(0xFF72889A),
    ),
    _SilverPurityOption(
      label: '700 Utility Silver',
      value: '70.00%',
      detail: 'Utensils, tableware and durable articles',
      icon: Icons.table_restaurant_rounded,
      accent: Color(0xFF849AA8),
    ),
    _SilverPurityOption(
      label: '600 Lightweight Silver',
      value: '60.00%',
      detail: 'Daily wear and lightweight commercial stock',
      icon: Icons.scale_rounded,
      accent: Color(0xFF5F7583),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _customCtrl = TextEditingController();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          physics: const BouncingScrollPhysics(),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 980;
              final mainPanel = _buildMainPanel();
              final sidePanel = _buildSidePanel();

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: mainPanel),
                    const SizedBox(width: 18),
                    SizedBox(width: 330, child: sidePanel),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  mainPanel,
                  const SizedBox(height: 18),
                  sidePanel,
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildMainPanel() {
    final ctrl = widget.ctrl;

    return Container(
      decoration:
          SilverStockStyles.cardWithAccent(SilverStockColors.brandSilver),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HeroBanner(ctrl: ctrl),
          const SizedBox(height: 24),
          Text(
            'Select Silver Intake Type',
            style: SilverStockStyles.pageTitle,
          ),
          const SizedBox(height: 6),
          Text(
            'Choose one fixed silver purity for a clean grade batch, or use Mixed Silver Supplier Invoice when one supplier bill contains multiple companies, item groups or purities.',
            style: GoogleFonts.inter(
              fontSize: 14,
              height: 1.6,
              color: SilverStockColors.textDark,
            ),
          ),
          const SizedBox(height: 22),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 960
                  ? 3
                  : constraints.maxWidth >= 620
                      ? 2
                      : 1;
              final itemWidth =
                  (constraints.maxWidth - ((columns - 1) * 12)) / columns;

              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: _presets.map((preset) {
                  final isSelected = ctrl.purityDisplay == preset.value;

                  return SizedBox(
                    width: itemWidth,
                    child: _PurityCard(
                      preset: preset,
                      isSelected: isSelected,
                      onTap: () {
                        ctrl.setPurity(preset.value);
                        setState(() {
                          _showPurityBuilder = false;
                          _customError = null;
                        });
                      },
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              _CreateSilverGradeButton(
                expanded: _showPurityBuilder,
                icon: Icons.add_rounded,
                label: _showPurityBuilder
                    ? 'Close Custom Purity Builder'
                    : 'Create Custom Silver Purity',
                onTap: () => setState(() {
                  _showPurityBuilder = !_showPurityBuilder;
                  _customError = null;
                }),
              ),
              _MixedSilverInvoiceButton(
                selected: ctrl.isMixedInvoiceMode,
                onTap: () {
                  ctrl.startMixedSupplierInvoice();
                  setState(() {
                    _showPurityBuilder = false;
                    _customError = null;
                  });
                },
              ),
            ],
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: _showPurityBuilder
                ? Padding(
                    key: const ValueKey('custom-silver-purity-builder'),
                    padding: const EdgeInsets.only(top: 14),
                    child: _CustomSilverPurityPanel(
                      purityCtrl: _customCtrl,
                      errorText: _customError,
                      onCreate: _createCustomPurity,
                    ),
                  )
                : const SizedBox.shrink(),
          ),
          const SizedBox(height: 24),
          ListenableBuilder(
            listenable: ctrl,
            builder: (_, __) => SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton.icon(
                onPressed: ctrl.canProceedFromPurity ? ctrl.nextStep : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: SilverStockColors.shellBg,
                  disabledBackgroundColor: SilverStockColors.inputBgLocked,
                  foregroundColor: Colors.white,
                  elevation: ctrl.canProceedFromPurity ? 2 : 0,
                  shadowColor: Colors.black.withValues(alpha: 0.16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(
                  'Continue to Item Entry',
                  style: GoogleFonts.manrope(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
          ListenableBuilder(
            listenable: ctrl,
            builder: (_, __) {
              if (ctrl.canProceedFromPurity) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  'Select a silver grade or mixed supplier invoice to continue.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: SilverStockColors.textDark,
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  void _createCustomPurity() {
    final purity = _parsePurity(_customCtrl.text);
    if (purity <= 0 || purity > 100) {
      setState(() {
        _customError = 'Enter a valid silver purity between 1 and 100.';
      });
      return;
    }

    final display = '${_formatPurity(purity)}%';
    widget.ctrl.setPurity('Custom');
    widget.ctrl.setCustomPurity(display);
    _customCtrl.clear();
    setState(() {
      _showPurityBuilder = false;
      _customError = null;
    });
  }

  double _parsePurity(String value) {
    final normalized = value.replaceAll('%', '').trim();
    return double.tryParse(normalized) ?? 0.0;
  }

  String _formatPurity(double value) {
    final fixed = value.toStringAsFixed(2);
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  }
}
