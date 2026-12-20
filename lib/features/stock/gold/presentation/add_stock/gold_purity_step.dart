import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lotus_erp/features/stock/gold/application/gold_purity_catalog_controller.dart';
import 'package:lotus_erp/features/stock/gold/application/gold_stock_controller.dart';
import 'package:lotus_erp/features/stock/gold/domain/models/gold_purity_profile.dart';
import 'package:lotus_erp/theme/stock/add_stock/add_stock_gold/gold_stock_theme.dart';

part 'gold_purity_cards.dart';
part 'gold_purity_stock_widgets.dart';
part 'gold_purity_shared_models.dart';
part 'gold_purity_step_profiles.dart';

class GoldPurityStep extends StatefulWidget {
  final GoldStockController ctrl;

  const GoldPurityStep({super.key, required this.ctrl});

  @override
  State<GoldPurityStep> createState() => _GoldPurityStepState();
}

class _GoldPurityStepState extends State<GoldPurityStep>
    with SingleTickerProviderStateMixin {
  void _updateView(VoidCallback change) => setState(change);

  late final GoldPurityCatalogController _catalog;
  late final TextEditingController _customNameCtrl;
  late final TextEditingController _customKaratCtrl;
  late final TextEditingController _customHallmarkCtrl;
  late final TextEditingController _customPercentCtrl;
  late final TextEditingController _customDescriptionCtrl;
  late final AnimationController _animCtrl;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  bool _showCustomBuilder = false;
  String? _customError;

  @override
  void initState() {
    super.initState();
    _catalog = GoldPurityCatalogController()..load();
    _customNameCtrl = TextEditingController();
    _customKaratCtrl = TextEditingController();
    _customHallmarkCtrl = TextEditingController();
    _customPercentCtrl = TextEditingController();
    _customDescriptionCtrl = TextEditingController();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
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
    _catalog.dispose();
    _customNameCtrl.dispose();
    _customKaratCtrl.dispose();
    _customHallmarkCtrl.dispose();
    _customPercentCtrl.dispose();
    _customDescriptionCtrl.dispose();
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
      decoration: GoldStockStyles.cardWithAccent(GoldStockColors.brandGold),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HeroBanner(ctrl: ctrl),
          const SizedBox(height: 24),
          Text(
            'Select Gold Purity Grade',
            style: _titleStyle(24),
          ),
          const SizedBox(height: 8),
          Text(
            'Choose the base purity for this gold stock batch. Item rows can add wastage later, and the final purity will be used for valuation, billing and inventory classification.',
            style: _bodyStyle(14),
          ),
          const SizedBox(height: 22),
          AnimatedBuilder(
            animation: _catalog,
            builder: (_, __) => _buildProfileGrid(),
          ),
          const SizedBox(height: 14),
          _CreateCustomGradeButton(
            expanded: _showCustomBuilder,
            onTap: () => setState(() {
              _showCustomBuilder = !_showCustomBuilder;
              _customError = null;
            }),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: _showCustomBuilder
                ? Padding(
                    key: const ValueKey('custom-grade-builder'),
                    padding: const EdgeInsets.only(top: 14),
                    child: _CustomGradePanel(
                      nameCtrl: _customNameCtrl,
                      karatCtrl: _customKaratCtrl,
                      hallmarkCtrl: _customHallmarkCtrl,
                      percentCtrl: _customPercentCtrl,
                      descriptionCtrl: _customDescriptionCtrl,
                      errorText: _customError,
                      onCreate: _createCustomProfile,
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
                  backgroundColor: GoldStockColors.shellBg,
                  disabledBackgroundColor: GoldStockColors.inputBgLocked,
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
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
          if (!ctrl.canProceedFromPurity) ...[
            const SizedBox(height: 10),
            Text(
              'Select a gold purity grade to continue.',
              style: _bodyStyle(13),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildProfileGrid() {
    if (_catalog.isLoading) {
      return const SizedBox(
        height: 120,
        child: Center(
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: GoldStockColors.brandGold,
          ),
        ),
      );
    }

    return LayoutBuilder(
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
          children: _catalog.profiles.map((profile) {
            return SizedBox(
              width: itemWidth,
              child: _PurityCard(
                profile: profile,
                tone: _toneFor(profile),
                icon: _iconFor(profile),
                isSelected: _isSelected(profile),
                onTap: () {
                  widget.ctrl.setPurity(profile.displayValue);
                  setState(() => _customError = null);
                },
                onDelete: profile.isCustom
                    ? () async {
                        if (_isSelected(profile)) {
                          widget.ctrl.setPurity('');
                        }
                        await _catalog.deleteCustomProfile(profile.id);
                      }
                    : null,
              ),
            );
          }).toList(),
        );
      },
    );
  }
}
