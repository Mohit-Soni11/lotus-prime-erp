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
              decoration: SalesPosStyles.panel(SalesPosColors.customerOutline),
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
                            color: const Color(0xFFD9F2E9),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: SalesPosColors.customerOutline)),
                        child: const Icon(
                          SalesPosIcons.profile,
                          color: Color(0xFF075F50),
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

                  LayoutBuilder(builder: (context, box) {
                    final mobile = CompositedTransformTarget(
                      link: _mobileSuggestionLink,
                      child: _buildInput(
                        label: "MOBILE",
                        hint: "10-digit",
                        controller: widget.ctrl.mobileCtrl,
                        isNumber: true,
                        icon: SalesPosIcons.mobilePhone,
                      ),
                    );
                    final name = CompositedTransformTarget(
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
                    );
                    final address = _buildInput(
                      label: "ADDRESS",
                      hint: widget.ctrl.isGstInvoice
                          ? "Delivery address, state, PIN"
                          : "Customer address",
                      controller: widget.ctrl.cityCtrl,
                      icon: SalesPosIcons.cityLocation,
                    );
                    final gst = _buildInput(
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
                    );
                    final create = _HoverAnimatedButton(
                        title: "Create Customer",
                        icon: SalesPosIcons.newCustomerAdd,
                        isPrimary: true,
                        onTap: _openCreateCustomerFlow);
                    final scale =
                        MediaQuery.textScalerOf(context).scale(14) / 14;
                    const gap = SizedBox(width: 12);
                    if (requiresGstDetails && box.maxWidth < 1080 * scale) {
                      return Column(children: [
                        Row(children: [
                          Expanded(flex: 2, child: mobile),
                          gap,
                          Expanded(flex: 3, child: name),
                          gap,
                          Expanded(flex: 3, child: gst)
                        ]),
                        const SizedBox(height: 12),
                        Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [Expanded(child: address), gap, create])
                      ]);
                    }
                    return Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          SizedBox(width: 162 * scale, child: mobile),
                          gap,
                          Expanded(child: name),
                          gap,
                          if (requiresGstDetails) ...[
                            SizedBox(width: 222 * scale, child: gst),
                            gap
                          ],
                          Expanded(child: address),
                          gap,
                          create
                        ]);
                  }),
                  if (widget.ctrl.canRequestRecipientDetails)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        controlAffinity: ListTileControlAffinity.leading,
                        dense: true,
                        visualDensity: VisualDensity.compact,
                        title: const Text(
                            'Print state code with address at customer request'),
                        value: widget.ctrl.recipientDetailsRequested,
                        onChanged: (checked) => widget.ctrl
                            .setRecipientDetailsRequested(checked == true),
                      ),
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
