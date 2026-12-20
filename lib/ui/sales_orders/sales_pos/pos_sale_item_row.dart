// ==========================================
// FILE: pos_sale_item_row.dart
// TYPE: Smart UI Component (UPGRADED)
// AUTHOR: Senior System Architect
// DESCRIPTION: Low-latency row component for the main cart table.
//               Strictly mapped Colors, Icons, and TextStyles.
// ==========================================

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../theme/sales/sales_pos_theme/sales_pos_theme.dart';
import '../../../models/sales_orders/sales_pos_enums/sales_pos_enums.dart';
import '../../../models/sales_orders/sales_pos_models/sales_pos_models.dart';
import '../../../logic/sales_orders/sales_pos/pos_billing_controller.dart';
import 'pos_stock_lookup_field.dart'; //  Stock lookup field is used by this row.
import 'shared_pos_components.dart';
import 'pos_invoice_unit_editor.dart';
part 'pos_sale_item_row_metal_and_weight.dart';
part 'pos_sale_item_row_charges.dart';
// Note: Make sure PosStockLookupModel is exported in sales_pos_models.dart
// ya usko explicitly import kar lena agar zaroorat ho.

class _PurityData {
  static List<String> forMetal(MetalType metal) {
    switch (metal) {
      case MetalType.gold:
        return ['24KT', '22KT', '18KT', '14KT', '9KT'];
      case MetalType.silver:
        return ['999', '925', '800', '700'];
      case MetalType.platinum:
        return ['950PT', '900PT', '850PT'];
      case MetalType.diamond:
        return ['VVS1', 'VVS2', 'VS1', 'VS2', 'SI1', 'SI2'];
    }
  }

  static String defaultFor(MetalType metal) => forMetal(metal).first;
}

class PosSaleItemRow extends StatefulWidget {
  final int index;
  final SaleItemModel item;
  final PosBillingController ctrl;

  const PosSaleItemRow({
    super.key,
    required this.index,
    required this.item,
    required this.ctrl,
  });

  @override
  State<PosSaleItemRow> createState() => _PosSaleItemRowState();
}

class _PosSaleItemRowState extends State<PosSaleItemRow> {
  void _updateView(VoidCallback change) => setState(change);

  late String _selectedPurity;
  late MetalType _lastMetal;
  late BillingMode _lastBillingMode;
  bool _isHovered = false;

  @override
  void initState() {
    super.initState();
    _lastMetal = widget.item.metal;
    _lastBillingMode = widget.ctrl.billingMode;
    final existing = widget.item.purityCtrl.text.trim();
    final options = _PurityData.forMetal(_lastMetal);
    _selectedPurity = options.contains(existing)
        ? existing
        : _PurityData.defaultFor(_lastMetal);

    if (widget.ctrl.billingMode == BillingMode.retail && existing.isEmpty) {
      widget.item.purityCtrl.text = _selectedPurity;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(widget.ctrl.applySaleItemMasterRate(widget.item));
    });
    widget.ctrl.addListener(_onCtrlChanged);
  }

  @override
  void dispose() {
    widget.ctrl.removeListener(_onCtrlChanged);
    super.dispose();
  }

  void _onCtrlChanged() {
    if (!mounted) return;
    final newMode = widget.ctrl.billingMode;
    if (_lastBillingMode != newMode) {
      _lastBillingMode = newMode;
      _syncModeState(newMode);
    }
  }

  void _syncModeState(BillingMode mode) {
    final isWholesale = mode == BillingMode.wholesale;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (isWholesale &&
          widget.item.makingChargeType == MakingChargeType.percentage) {
        widget.item.toggleMakingChargeType(isWholesale: true);
      }
      if (!isWholesale &&
          widget.item.makingChargeType == MakingChargeType.perKg) {
        widget.item.toggleMakingChargeType(isWholesale: false);
      }
      if (!isWholesale && widget.item.isLessPerPiece) {
        widget.item.toggleLessWeightType();
      }
    });
  }

  void _onMetalChanged(MetalType newMetal) {
    widget.item.updateMetal(newMetal);
    if (widget.ctrl.billingMode == BillingMode.retail) {
      setState(() {
        _lastMetal = newMetal;
        _selectedPurity = _PurityData.defaultFor(newMetal);
        widget.item.purityCtrl.text = _selectedPurity;
      });
    } else {
      setState(() => _lastMetal = newMetal);
    }
    unawaited(widget.ctrl.applySaleItemMasterRate(widget.item, force: true));
  }

  void _onPurityChanged(String value) {
    if (_selectedPurity != value) {
      setState(() => _selectedPurity = value);
    }
    unawaited(widget.ctrl.applySaleItemMasterRate(widget.item));
  }

  Color _metalColor(MetalType metal) {
    switch (metal) {
      case MetalType.gold:
        return SalesPosColors.goldInk;
      case MetalType.silver:
        return SalesPosColors.brandSilver;
      case MetalType.platinum:
        return SalesPosColors.brandPlatinum;
      case MetalType.diamond:
        return SalesPosColors.brandDiamond;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      onFocusChange: (hasFocus) {
        if (hasFocus) widget.ctrl.activeRowIndex = widget.index;
      },
      child: ListenableBuilder(
        listenable: widget.item,
        builder: (context, _) {
          if (widget.item.metal != _lastMetal) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) _onMetalChanged(widget.item.metal);
            });
          }

          final metalColor = _metalColor(widget.item.metal);
          final isEven = widget.index % 2 == 0;
          final isWholesale = widget.ctrl.billingMode == BillingMode.wholesale;

          return MouseRegion(
            onEnter: (_) => setState(() => _isHovered = true),
            onExit: (_) => setState(() => _isHovered = false),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: _isHovered
                    ? SalesPosColors.cardHoverBg
                    : (isEven
                        ? SalesPosColors.bodyPanelBg
                        : SalesPosColors.bodyBg),
                border: const Border(
                    bottom:
                        BorderSide(color: SalesPosColors.bodyBorder, width: 1)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                      flex: 1, child: _buildSNo(widget.index + 1, metalColor)),
                  const SizedBox(width: 6),
                  Expanded(flex: 3, child: _buildMetalDropdown(metalColor)),
                  const SizedBox(width: 6),

                  //  Description with autocomplete suggestions
                  Expanded(
                    flex: isWholesale ? 3 : 4,
                    child: _DescriptionWithSuggestions(
                      item: widget.item,
                      ctrl: widget.ctrl,
                      rowIndex: widget.index,
                      onSubmitted: (_) => widget.item.pcsFocus.requestFocus(),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(flex: 2, child: _buildPcsField(isWholesale)),
                  const SizedBox(width: 6),

                  if (!isWholesale) ...[
                    Expanded(
                      flex: 3,
                      child: _HuidWithSuggestions(
                        item: widget.item,
                        ctrl: widget.ctrl,
                        rowIndex: widget.index,
                        onSubmitted: (_) async {
                          await widget.ctrl.tryAutofillByHuid(widget.index);
                          widget.item.purityFocus.requestFocus();
                        },
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(flex: 2, child: _buildPurityDropdown(metalColor)),
                    const SizedBox(width: 6),
                  ],

                  Expanded(
                    flex: 2,
                    child: PosAtomicTextField(
                      controller: widget.item.grossCtrl,
                      hint: "0.000",
                      isNumber: true,
                      focusNode: widget.item.grossFocus,
                      textInputAction: TextInputAction.next,
                      onSubmitted: (_) => widget.item.lessFocus.requestFocus(),
                    ),
                  ),
                  const SizedBox(width: 6),

                  Expanded(
                    flex: isWholesale ? 3 : 2,
                    child: isWholesale
                        ? _buildLessField()
                        : PosAtomicTextField(
                            controller: widget.item.lessCtrl,
                            hint: "0.000",
                            isNumber: true,
                            focusNode: widget.item.lessFocus,
                            textInputAction: TextInputAction.next,
                            onSubmitted: (_) =>
                                widget.item.rateFocus.requestFocus(),
                          ),
                  ),
                  const SizedBox(width: 6),

                  Expanded(
                    flex: 2,
                    child: _buildAutoCell(
                      value: widget.item.netWt.toStringAsFixed(3),
                      color: metalColor,
                      align: TextAlign.center,
                    ),
                  ),
                  const SizedBox(width: 6),

                  if (isWholesale) ...[
                    Expanded(
                      flex: 2,
                      child: _buildTunchField(metalColor),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 2,
                      child: _buildAutoCell(
                        value: widget.item.fineWt.toStringAsFixed(3),
                        color: metalColor,
                        align: TextAlign.center,
                        isBold: true,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 3,
                      child: _buildMakingField(isWholesale),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 3,
                      child: _buildAutoCell(
                        value:
                            "Rs ${widget.item.wholesaleLabourAmt.toStringAsFixed(2)}",
                        color: SalesPosColors.bodyTextMain,
                        align: TextAlign.right,
                        isBold: true,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ] else ...[
                    Expanded(
                      flex: 3,
                      child: PosAtomicTextField(
                        controller: widget.item.rateCtrl,
                        hint: "Rate",
                        isNumber: true,
                        focusNode: widget.item.rateFocus,
                        textInputAction: TextInputAction.next,
                        onSubmitted: (_) =>
                            widget.item.makingFocus.requestFocus(),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(flex: 3, child: _buildMakingField(isWholesale)),
                    const SizedBox(width: 6),
                    Expanded(
                      flex: 3,
                      child: _buildSaleTotalCell(),
                    ),
                    const SizedBox(width: 6),
                  ],

                  Expanded(flex: 1, child: _buildDeleteBtn()),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ==========================================
//  CLEAN WIDGETS USING PosStockLookupField
// ==========================================

class _DescriptionWithSuggestions extends StatelessWidget {
  final SaleItemModel item;
  final PosBillingController ctrl;
  final int rowIndex;
  final Function(String)? onSubmitted;

  const _DescriptionWithSuggestions({
    required this.item,
    required this.ctrl,
    required this.rowIndex,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return PosStockLookupField(
      listenable: ctrl,
      controller: item.descCtrl,
      hint: "Description",
      focusNode: item.firstFieldFocus,
      textInputAction: TextInputAction.next,
      onSubmitted: onSubmitted,
      onSearch: (query) async {
        await ctrl.searchDescriptions(
          query,
          rowIndex,
          item.metal,
          item.purityCtrl.text,
        );
      },
      getSuggestions: () => ctrl.getDescSuggestionsForRow(rowIndex),
      overlayWidth: 460,
      onSelected: (selection) {
        ctrl.applyStockSuggestionToRow(
          rowIndex: rowIndex,
          suggestion: selection,
        );
      },
      onClearSuggestions: () {
        ctrl.clearDescriptionSuggestions();
      },
    );
  }
}

class _HuidWithSuggestions extends StatelessWidget {
  final SaleItemModel item;
  final PosBillingController ctrl;
  final int rowIndex;
  final Function(String)? onSubmitted;

  const _HuidWithSuggestions({
    required this.item,
    required this.ctrl,
    required this.rowIndex,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final controllers = item.huidControllers;
    final focusNodes = item.huidFocusNodes;
    if (item.huidSlotCount > 1) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var index = 0; index < item.huidSlotCount; index++) ...[
            PosStockLookupField(
              listenable: ctrl,
              controller: controllers[index],
              hint: 'HUID ${index + 1}',
              focusNode: focusNodes[index],
              textInputAction: TextInputAction.next,
              onSubmitted: (_) {
                if (index < item.huidSlotCount - 1) {
                  focusNodes[index + 1].requestFocus();
                } else {
                  onSubmitted?.call(item.huidText);
                }
              },
              onSearch: (query) async {
                await ctrl.searchHuids(
                  query,
                  rowIndex,
                  item.metal,
                  item.purityCtrl.text,
                );
              },
              getSuggestions: () => ctrl.getHuidSuggestionsForRow(rowIndex),
              onSelected: (selection) async {
                ctrl.applyStockSuggestionToRow(
                  rowIndex: rowIndex,
                  suggestion: selection,
                );
              },
              onClearSuggestions: () {
                ctrl.clearHuidSuggestions();
              },
              overlayWidth: 360,
            ),
            if (index < item.huidSlotCount - 1) const SizedBox(height: 5),
          ],
        ],
      );
    }

    return PosStockLookupField(
      listenable: ctrl,
      controller: item.huidCtrl,
      hint: item.pcs > 1 ? "HUID Set" : "HUID",
      focusNode: item.huidFocus,
      textInputAction: TextInputAction.next,
      onSubmitted: onSubmitted,
      onSearch: (query) async {
        await ctrl.searchHuids(
          query,
          rowIndex,
          item.metal,
          item.purityCtrl.text,
        );
      },
      getSuggestions: () => ctrl.getHuidSuggestionsForRow(rowIndex),
      onSelected: (selection) async {
        ctrl.applyStockSuggestionToRow(
          rowIndex: rowIndex,
          suggestion: selection,
        );
      },
      onClearSuggestions: () {
        ctrl.clearHuidSuggestions();
      },
      overlayWidth: 360,
    );
  }
}
