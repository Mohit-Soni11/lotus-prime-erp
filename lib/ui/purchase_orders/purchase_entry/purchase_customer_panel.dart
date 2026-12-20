import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../logic/purchase/purchase_entry_controller.dart';
import '../../../models/customer/customer_list/customer_list_ui_model.dart';
import '../../../theme/purchase/purchase_entry/purchase_entry_theme.dart';
import 'package:lotus_erp/core/feedback/app_feedback.dart';
import '../../customer/add_customer/add_customer_screen.dart';
import 'purchase_seller_photo_card.dart';
part 'purchase_customer_panel_seller_search.dart';
part 'purchase_customer_panel_customer_status.dart';
part 'purchase_customer_panel_identity_fields.dart';

class PurchaseCustomerPanel extends StatefulWidget {
  final PurchaseEntryController ctrl;

  const PurchaseCustomerPanel({super.key, required this.ctrl});

  @override
  State<PurchaseCustomerPanel> createState() => _PurchaseCustomerPanelState();
}

class _PurchaseCustomerPanelState extends State<PurchaseCustomerPanel>
    with SingleTickerProviderStateMixin {
  void _updateView(VoidCallback change) => setState(change);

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
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));

    Future.delayed(const Duration(milliseconds: 50), () {
      if (mounted) {
        _animCtrl.forward();
      }
    });

    widget.ctrl.nameCtrl.addListener(_onNameChanged);
    widget.ctrl.mobileCtrl.addListener(_onMobileChanged);
    widget.ctrl.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _removeSuggestionOverlay();
    widget.ctrl.nameCtrl.removeListener(_onNameChanged);
    widget.ctrl.mobileCtrl.removeListener(_onMobileChanged);
    widget.ctrl.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onNameChanged() {
    _isMobileActive = false;
    widget.ctrl.searchCustomers(widget.ctrl.nameCtrl.text);
  }

  void _onMobileChanged() {
    _isMobileActive = true;
    widget.ctrl.searchCustomers(widget.ctrl.mobileCtrl.text);
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: PurchaseEntryColors.bodyPanel,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color:
                    PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.10),
                blurRadius: 20,
                spreadRadius: 2,
                offset: const Offset(0, 4),
              ),
              const BoxShadow(
                color: PurchaseEntryColors.shadowDark,
                blurRadius: 10,
                offset: Offset(0, 2),
              ),
            ],
            border: Border.all(
              color: PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.25),
              width: 1.5,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildHeader(),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (context, constraints) {
                  final singleColumn = constraints.maxWidth < 760;
                  final twoColumn = constraints.maxWidth < 1120;

                  final mobileField = CompositedTransformTarget(
                    link: _mobileSuggestionLink,
                    child: _buildInput(
                      label: 'MOBILE',
                      hint: '10-digit',
                      controller: widget.ctrl.mobileCtrl,
                      isNumber: true,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      icon: PurchaseEntryIcons.mobilePhone,
                    ),
                  );

                  final nameField = CompositedTransformTarget(
                    link: _nameSuggestionLink,
                    child: _buildInput(
                      label: 'SELLER NAME',
                      hint: 'Enter full name',
                      controller: widget.ctrl.nameCtrl,
                      inputFormatters: [
                        FilteringTextInputFormatter.allow(
                          RegExp(r"[a-zA-Z ]"),
                        ),
                      ],
                      textCapitalization: TextCapitalization.words,
                      icon: PurchaseEntryIcons.customerName,
                    ),
                  );

                  final addressField = _buildInput(
                    label: 'ADDRESS',
                    hint: 'Full seller address',
                    controller: widget.ctrl.cityCtrl,
                    textCapitalization: TextCapitalization.words,
                    icon: PurchaseEntryIcons.cityLocation,
                  );

                  final identityField = _buildInput(
                    label: 'PAN / AADHAAR ID',
                    hint: 'PAN or Aadhaar number',
                    controller: widget.ctrl.panCtrl,
                    isCaps: true,
                    textCapitalization: TextCapitalization.characters,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r"[a-zA-Z0-9]")),
                    ],
                    icon: PurchaseEntryIcons.panCard,
                  );

                  if (singleColumn) {
                    return Column(
                      children: [
                        mobileField,
                        const SizedBox(height: 12),
                        nameField,
                        const SizedBox(height: 12),
                        addressField,
                        const SizedBox(height: 12),
                        identityField,
                        const SizedBox(height: 16),
                        _buildActionRow(),
                      ],
                    );
                  }

                  if (twoColumn) {
                    final halfWidth = (constraints.maxWidth - 12) / 2;
                    return Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            SizedBox(width: halfWidth, child: mobileField),
                            const SizedBox(width: 12),
                            SizedBox(width: halfWidth, child: nameField),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            SizedBox(width: halfWidth, child: addressField),
                            const SizedBox(width: 12),
                            SizedBox(width: halfWidth, child: identityField),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _buildActionRow(),
                      ],
                    );
                  }

                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(flex: 3, child: mobileField),
                      const SizedBox(width: 12),
                      Expanded(flex: 3, child: nameField),
                      const SizedBox(width: 12),
                      Expanded(flex: 6, child: addressField),
                      const SizedBox(width: 12),
                      Expanded(flex: 3, child: identityField),
                      const SizedBox(width: 16),
                      SizedBox(
                        width: 142,
                        child: _ActionButton(
                          title: 'Create Seller',
                          icon: PurchaseEntryIcons.newSeller,
                          isPrimary: true,
                          onTap: _openCreateFlow,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              PurchaseSellerPhotoCard(ctrl: widget.ctrl),
              if (widget.ctrl.hasSelectedCounterparty ||
                  widget.ctrl.counterpartNotFound) ...[
                const SizedBox(height: 16),
                _buildStatusCard(),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _PurchaseLookupDropdown extends StatelessWidget {
  final PurchaseEntryController ctrl;
  final Future<void> Function(CustomerListItemModel customer) onSelectCustomer;

  const _PurchaseLookupDropdown({
    required this.ctrl,
    required this.onSelectCustomer,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxHeight: 280),
      decoration: BoxDecoration(
        color: PurchaseEntryColors.bodyPanel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: PurchaseEntryColors.bodyBorder),
        boxShadow: const [
          BoxShadow(
            color: PurchaseEntryColors.shadowDark,
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: 8),
        shrinkWrap: true,
        itemCount: ctrl.customerSuggestions.length,
        separatorBuilder: (_, __) => const Divider(
          height: 1,
          color: PurchaseEntryColors.bodyBorder,
        ),
        itemBuilder: (context, index) {
          final customer = ctrl.customerSuggestions[index];
          return ListTile(
            dense: true,
            leading: CircleAvatar(
              backgroundColor:
                  PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.12),
              child: Text(
                customer.initials,
                style: const TextStyle(
                  color: PurchaseEntryColors.purchaseAccent,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            title: Text(
              customer.name,
              style: const TextStyle(
                color: PurchaseEntryColors.textMain,
                fontWeight: FontWeight.w700,
              ),
            ),
            subtitle: Text(
              [customer.mobile, customer.city]
                  .where((value) => value.isNotEmpty)
                  .join(' | '),
              style: PurchaseEntryStyles.subTitleMuted,
            ),
            onTap: () => onSelectCustomer(customer),
          );
        },
      ),
    );
  }
}

class _ActionButton extends StatefulWidget {
  final String title;
  final IconData icon;
  final bool isPrimary;
  final VoidCallback onTap;

  const _ActionButton({
    required this.title,
    required this.icon,
    required this.onTap,
    this.isPrimary = false,
  });

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final background = widget.isPrimary
        ? PurchaseEntryColors.purchaseAccent
        : PurchaseEntryColors.bodyBg;
    final foreground =
        widget.isPrimary ? Colors.white : PurchaseEntryColors.purchaseAccent;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 44,
          decoration: BoxDecoration(
            color: _isHovered
                ? background.withValues(alpha: widget.isPrimary ? 0.92 : 1)
                : background,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: widget.isPrimary
                  ? PurchaseEntryColors.purchaseAccent
                  : PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.25),
            ),
            boxShadow: _isHovered && widget.isPrimary
                ? [
                    BoxShadow(
                      color: PurchaseEntryColors.purchaseAccent
                          .withValues(alpha: 0.24),
                      blurRadius: 14,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(widget.icon, color: foreground, size: 18),
              const SizedBox(width: 8),
              Text(
                widget.title,
                style: TextStyle(
                  color: foreground,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrimaryActionChip extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  const _PrimaryActionChip({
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
              PurchaseEntryColors.purchaseAccent,
              PurchaseEntryColors.purchaseAccentMid,
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: PurchaseEntryColors.purchaseAccent.withValues(alpha: 0.28),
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
              style: const TextStyle(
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
