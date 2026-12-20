// ==========================================
// FILE: pos_customer_details_panel.dart
// TYPE: UI Component
// DESCRIPTION: Customer entry, customer lookup, suggestion overlay, and customer history panel for POS billing.
// ==========================================

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/sales/sales_pos_theme/sales_pos_theme.dart';
import '../../../logic/sales_orders/sales_pos/pos_billing_controller.dart';
import 'customer_history/pos_customer_history_card.dart';
import 'package:lotus_erp/core/feedback/app_feedback.dart';
import '../../customer/add_customer/add_customer_screen.dart';
part 'customer_panel/customer_overlay.dart';
part 'customer_panel/customer_input.dart';
part 'customer_panel/suggestion_dropdown.dart';
part 'customer_panel/quick_add_actions.dart';

class PosCustomerDetailsPanel extends StatefulWidget {
  final PosBillingController ctrl;

  const PosCustomerDetailsPanel({
    super.key,
    required this.ctrl,
  });

  @override
  State<PosCustomerDetailsPanel> createState() =>
      _PosCustomerDetailsPanelState();
}

class _PosCustomerDetailsPanelState extends State<PosCustomerDetailsPanel>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animCtrl;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  // Dono fields ke liye alag-alag LayerLink
  final LayerLink _mobileSuggestionLink = LayerLink();
  final LayerLink _nameSuggestionLink = LayerLink();

  OverlayEntry? _suggestionOverlay;

  // Tracks whether the mobile or name field is active.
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
      if (mounted) _animCtrl.forward();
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
    // Skip name lookup when the selected customer already matches.
    if (widget.ctrl.selectedCustomer != null) {
      if (widget.ctrl.nameCtrl.text == widget.ctrl.selectedCustomer!.name) {
        return;
      }
      widget.ctrl.selectedCustomer =
          null; // Customer selection has been cleared.
    }
    widget.ctrl.searchCustomersByName(widget.ctrl.nameCtrl.text);
  }

  void _onMobileChanged() {
    _isMobileActive = true;
    // Skip mobile lookup when the selected customer already matches.
    if (widget.ctrl.selectedCustomer != null) {
      if (widget.ctrl.mobileCtrl.text == widget.ctrl.selectedCustomer!.mobile) {
        return;
      }
      widget.ctrl.selectedCustomer =
          null; // Customer selection has been cleared.
    }
    final mobile = widget.ctrl.mobileCtrl.text.trim();
    // 1 character se hi search
    if (mobile.isNotEmpty) {
      widget.ctrl.searchCustomersByName(mobile);
    } else {
      widget.ctrl.clearCustomerSuggestions();
    }
  }

  void _onControllerChanged() {
    if (!mounted) return;

    // setState is required when selectedCustomer changes.
    //         (select ya deselect), widget rebuild ho aur history card
    //         so the history card visibility updates during build.
    //         The selectedCustomer null check alone is insufficient.
    setState(() {});

    final suggestions = widget.ctrl.customerSuggestions;
    final notFound = widget.ctrl.customerNotFound;

    if (suggestions.isEmpty && !notFound) {
      _removeSuggestionOverlay();
    } else {
      _showSuggestionOverlay();
    }
  }

  void _removeSuggestionOverlay() {
    _suggestionOverlay?.remove();
    _suggestionOverlay = null;
  }

  @override
  Widget build(BuildContext context) {
    final requiresGstDetails = widget.ctrl.isB2BTaxInvoice;

    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: SalesPosColors.customerCardBg,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: SalesPosColors.brandGold.withValues(alpha: 0.12),
                    blurRadius: 20,
                    spreadRadius: 2,
                    offset: const Offset(0, 4),
                  ),
                  const BoxShadow(
                    color: SalesPosColors.shadowDark,
                    blurRadius: 10,
                    spreadRadius: 0,
                    offset: Offset(0, 2),
                  ),
                ],
                border: Border.all(
                  color: SalesPosColors.brandGold.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  // --- HEADER ---
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              SalesPosColors.goldGradientStart,
                              SalesPosColors.brandGold,
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: SalesPosColors.brandGold
                                  .withValues(alpha: 0.4),
                              blurRadius: 10,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: const Icon(
                          SalesPosIcons.profile,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "CUSTOMER DETAILS",
                            style: SalesPosStyles.highVisHeader,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            requiresGstDetails
                                ? "Select a registered customer for GSTIN billing"
                                : "Search or add a new customer",
                            style: SalesPosStyles.subTitleMuted,
                          ),
                        ],
                      ),
                      const Spacer(),
                      ListenableBuilder(
                        listenable: widget.ctrl,
                        builder: (context, _) {
                          if (_noCustomerFound) {
                            return _HeaderQuickAddButton(
                              onTap: _quickAddCustomer,
                            );
                          }
                          return const _PosSessionBadge();
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // --- DIVIDER ---
                  Container(
                    height: 1.5,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          SalesPosColors.brandGold.withValues(alpha: 0.5),
                          SalesPosColors.brandGold.withValues(alpha: 0.1),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // --- FIELDS + BUTTONS ---
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      //  MOBILE FIELD  -  apna LayerLink
                      Expanded(
                        flex: 2,
                        child: CompositedTransformTarget(
                          link: _mobileSuggestionLink,
                          child: _buildInput(
                            label: "MOBILE",
                            hint: "10-digit",
                            controller: widget.ctrl.mobileCtrl,
                            isNumber: true,
                            icon: SalesPosIcons.mobilePhone,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      //  NAME FIELD  -  apna LayerLink
                      Expanded(
                        flex: 3,
                        child: CompositedTransformTarget(
                          link: _nameSuggestionLink,
                          child: _buildInput(
                            label: "CUSTOMER NAME",
                            hint: "Enter full name",
                            controller: widget.ctrl.nameCtrl,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r"[a-zA-Z ]"),
                              ),
                            ],
                            textCapitalization: TextCapitalization.words,
                            icon: SalesPosIcons.customerName,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),

                      if (requiresGstDetails) ...[
                        Expanded(
                          flex: 3,
                          child: _buildInput(
                            label: "CUSTOMER GSTIN",
                            hint: "15-character GSTIN",
                            controller: widget.ctrl.gstCtrl,
                            isCaps: true,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r"[a-zA-Z0-9]"),
                              ),
                              LengthLimitingTextInputFormatter(15),
                            ],
                            icon: Icons.badge_rounded,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],

                      Expanded(
                        flex: requiresGstDetails ? 4 : 5,
                        child: _buildInput(
                          label: "ADDRESS",
                          hint: "Customer address",
                          controller: widget.ctrl.cityCtrl,
                          icon: SalesPosIcons.cityLocation,
                        ),
                      ),
                      const SizedBox(width: 16),

                      //  BUTTONS
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _HoverAnimatedButton(
                            title: "Create Customer",
                            icon: SalesPosIcons.newCustomerAdd,
                            isPrimary: true,
                            onTap: _openCreateCustomerFlow,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            //  Customer history card displayed after customer selection.
            if (widget.ctrl.selectedCustomer != null) ...[
              const SizedBox(height: 10),
              PosCustomerHistoryCard(ctrl: widget.ctrl),
            ],
          ],
        ),
      ),
    );
  }
}
