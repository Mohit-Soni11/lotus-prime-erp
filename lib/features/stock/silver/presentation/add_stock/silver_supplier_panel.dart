import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lotus_erp/features/stock/silver/application/silver_stock_controller.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/supplier/supplier_model.dart';
import 'package:lotus_erp/theme/stock/add_stock/add_stock_silver/silver_stock_theme.dart';
import 'package:lotus_erp/features/stock/shared/presentation/supplier/add_supplier/add_supplier_screen.dart';
part 'silver_supplier_panel_supplier_details.dart';
part 'silver_supplier_panel_inputs.dart';

class AddSilverStockSupplierPanel extends StatefulWidget {
  final SilverStockController ctrl;

  const AddSilverStockSupplierPanel({super.key, required this.ctrl});

  @override
  State<AddSilverStockSupplierPanel> createState() =>
      _AddSilverStockSupplierPanelState();
}

class _AddSilverStockSupplierPanelState
    extends State<AddSilverStockSupplierPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animCtrl;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  final LayerLink _mobileSuggestionLink = LayerLink();
  final LayerLink _nameSuggestionLink = LayerLink();

  OverlayEntry? _suggestionOverlay;
  bool _isMobileActive = false;

  @override
  void initState() {
    super.initState();

    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeInOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));

    Future.delayed(const Duration(milliseconds: 40), () {
      if (mounted) {
        _animCtrl.forward();
      }
    });

    widget.ctrl.supplierNameCtrl.addListener(_onNameChanged);
    widget.ctrl.supplierMobileCtrl.addListener(_onMobileChanged);
    widget.ctrl.addListener(_onControllerChanged);

    if (!widget.ctrl.sameForAll) {
      widget.ctrl.setSameForAll(true);
    }
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _removeSuggestionOverlay();
    widget.ctrl.supplierNameCtrl.removeListener(_onNameChanged);
    widget.ctrl.supplierMobileCtrl.removeListener(_onMobileChanged);
    widget.ctrl.removeListener(_onControllerChanged);
    super.dispose();
  }

  List<SupplierListItemModel> get _activeSuggestions {
    final query = _isMobileActive
        ? widget.ctrl.supplierMobileCtrl.text.trim().toLowerCase()
        : widget.ctrl.supplierNameCtrl.text.trim().toLowerCase();

    if (query.isEmpty) {
      return const [];
    }

    return widget.ctrl.suppliers
        .where(
          (s) =>
              s.businessName.toLowerCase().contains(query) ||
              s.mobile.contains(query) ||
              (s.contactPersonName ?? '').toLowerCase().contains(query),
        )
        .take(8)
        .toList(growable: false);
  }

  bool get _notFound {
    final text = _isMobileActive
        ? widget.ctrl.supplierMobileCtrl.text.trim()
        : widget.ctrl.supplierNameCtrl.text.trim();
    return text.isNotEmpty && _activeSuggestions.isEmpty;
  }

  void _onNameChanged() {
    if (widget.ctrl.isApplyingSupplierProfile) {
      return;
    }
    _isMobileActive = false;
    final linked = widget.ctrl.linkedSupplier;
    final text = widget.ctrl.supplierNameCtrl.text;
    if (linked != null && linked.businessName == text) {
      return;
    }
    widget.ctrl.setSessionSupplierText(text);
  }

  void _onMobileChanged() {
    if (widget.ctrl.isApplyingSupplierProfile) {
      return;
    }
    _isMobileActive = true;
    final linked = widget.ctrl.linkedSupplier;
    final text = widget.ctrl.supplierMobileCtrl.text;
    if (linked != null && linked.mobile == text) {
      return;
    }
    widget.ctrl.updateSupplierMobileText(text);
  }

  void _onControllerChanged() {
    if (!mounted) {
      return;
    }
    setState(() {});

    // ✅ FIX: Supplier already linked hai toh overlay dobara mat dikhao.
    // setSessionSupplier() ke baad controller notify hota hai aur yahan
    // phir se suggestions show ho jaate the — isliye yeh check zaroori hai.
    if (widget.ctrl.hasLinkedSupplier) {
      _removeSuggestionOverlay();
      return;
    }

    if (_activeSuggestions.isEmpty) {
      _removeSuggestionOverlay();
    } else {
      _showSuggestionOverlay();
    }
  }

  void _removeSuggestionOverlay() {
    _suggestionOverlay?.remove();
    _suggestionOverlay = null;
  }

  void _showSuggestionOverlay() {
    if (!mounted) {
      return;
    }
    _removeSuggestionOverlay();

    final activeLink =
        _isMobileActive ? _mobileSuggestionLink : _nameSuggestionLink;

    _suggestionOverlay = OverlayEntry(
      builder: (context) {
        final screenWidth = MediaQuery.sizeOf(context).width;
        final width = screenWidth > 430
            ? 340.0
            : (screenWidth - 28).clamp(240.0, 340.0).toDouble();

        return Positioned(
          top: 0,
          left: 0,
          width: width,
          child: CompositedTransformFollower(
            link: activeLink,
            showWhenUnlinked: false,
            offset: const Offset(0, 54),
            child: Material(
              color: Colors.transparent,
              elevation: 8,
              borderRadius: BorderRadius.circular(12),
              child: _SilverSupplierLookupDropdown(
                suppliers: _activeSuggestions,
                onSelected: (supplier) {
                  FocusScope.of(context).unfocus();
                  widget.ctrl.setSessionSupplier(supplier);
                  _removeSuggestionOverlay();
                },
              ),
            ),
          ),
        );
      },
    );

    Overlay.of(context).insert(_suggestionOverlay!);
  }

  Future<void> _openCreateSupplier() async {
    _removeSuggestionOverlay();
    FocusScope.of(context).unfocus();

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddSupplierScreen(
          onBack: () => Navigator.pop(context),
          onSaved: () => Navigator.pop(context),
        ),
      ),
    );

    if (!mounted) {
      return;
    }
    await widget.ctrl.reloadSuppliers();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: SilverStockColors.cardBg,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: SilverStockColors.brandSilver.withValues(alpha: 0.10),
                blurRadius: 24,
                spreadRadius: 1,
                offset: const Offset(0, 4),
              ),
              const BoxShadow(
                color: SilverStockColors.shadowMedium,
                blurRadius: 10,
                offset: Offset(0, 2),
              ),
            ],
            border: Border.all(
              color: SilverStockColors.brandSilver.withValues(alpha: 0.22),
              width: 1.5,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 14),
              Container(
                height: 1.5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      SilverStockColors.brandSilver.withValues(alpha: 0.48),
                      SilverStockColors.brandSilver.withValues(alpha: 0.10),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _buildInputsRow(),
              const SizedBox(height: 14),
              _buildStateCard(),
            ],
          ),
        ),
      ),
    );
  }
}

class _SilverSupplierLookupDropdown extends StatelessWidget {
  final List<SupplierListItemModel> suppliers;
  final ValueChanged<SupplierListItemModel> onSelected;

  const _SilverSupplierLookupDropdown({
    required this.suppliers,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 280),
      decoration: BoxDecoration(
        color: SilverStockColors.cardBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SilverStockColors.cardBorder),
        boxShadow: const [
          BoxShadow(
            color: SilverStockColors.shadowMedium,
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        shrinkWrap: true,
        itemCount: suppliers.length,
        separatorBuilder: (_, __) =>
            const Divider(height: 1, color: SilverStockColors.cardBorder),
        itemBuilder: (context, index) {
          final supplier = suppliers[index];
          return ListTile(
            dense: true,
            leading: CircleAvatar(
              backgroundColor:
                  SilverStockColors.brandSilver.withValues(alpha: 0.12),
              child: Text(
                supplier.avatarInitial,
                style: const TextStyle(
                  color: SilverStockColors.silverAccent,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            title: Text(
              supplier.businessName,
              style: SilverStockStyles.sectionTitle.copyWith(
                color: SilverStockColors.textDark,
              ),
            ),
            subtitle: Text(
              [
                supplier.mobile,
                supplier.supplierType.label,
              ].where((v) => v.isNotEmpty).join(' | '),
              style: SilverStockStyles.caption.copyWith(fontSize: 12),
            ),
            onTap: () => onSelected(supplier),
          );
        },
      ),
    );
  }
}

class _SilverPrimaryActionChip extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const _SilverPrimaryActionChip({
    required this.title,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              SilverStockColors.gradientStart,
              SilverStockColors.brandSilver,
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: SilverStockColors.brandSilver.withValues(alpha: 0.28),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(width: 6),
            Text(
              title,
              style: SilverStockStyles.caption.copyWith(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SilverStatusBadge extends StatelessWidget {
  final String label;

  const _SilverStatusBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: SilverStockColors.brandSilver.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: SilverStockColors.brandSilver.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: SilverStockColors.brandSilver,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: SilverStockStyles.caption.copyWith(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: SilverStockColors.silverAccent,
            ),
          ),
        ],
      ),
    );
  }
}
