part of 'add_stock_item_row_card.dart';

extension _AddStockItemRowCardDetails on _AddStockItemRowCardState {
  Widget _buildHeader(
    StockRowEntry row,
    AddStockController ctrl,
    String? error,
  ) {
    return InkWell(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      onTap: () => _updateView(() => _expanded = !_expanded),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
        child: Column(
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 16,
                  backgroundColor: AddStockColors.brandGoldLight,
                  child: Text(
                    '${widget.index}',
                    style: GoogleFonts.manrope(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      color: AddStockColors.brandGold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        row.itemName.trim().isEmpty
                            ? 'New Item'
                            : row.itemName.trim(),
                        style: GoogleFonts.manrope(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AddStockColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _summaryChip(
                            '${row.quantity} ${row.unit.label}',
                          ),
                          _summaryChip(
                            '${row.grossWeight.toStringAsFixed(3)}g',
                          ),
                          _summaryChip(
                            '${row.netWeight.toStringAsFixed(3)}g net',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                if (ctrl.rowCount > 1)
                  IconButton(
                    tooltip: 'Remove row',
                    onPressed: () => ctrl.removeRow(row.id),
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AddStockColors.danger,
                    ),
                  ),
                Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up_rounded
                      : Icons.keyboard_arrow_down_rounded,
                  color: AddStockColors.textMuted,
                ),
              ],
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: AddStockColors.dangerBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AddStockColors.danger.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 16,
                      color: AddStockColors.danger,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        error,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AddStockColors.danger,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBody(StockRowEntry row, AddStockController ctrl, String? error) {
    return LayoutBuilder(
      builder: (context, constraints) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            children: [
              _section(
                title: AddStockStrings.secBasicInfo,
                subtitle: AddStockStrings.descBasicInfo,
                icon: AddStockIcons.basicInfo,
                accent: AddStockColors.brandGold,
                width: constraints.maxWidth,
                children: [
                  _textField(
                    label: AddStockStrings.lblItemName,
                    controller: _itemNameCtrl,
                    onChanged: (value) => ctrl.updateItemName(row.id, value),
                    hintText: AddStockStrings.hintItemName,
                  ),
                  _dropdownField<JewelleryUnit>(
                    label: 'Stock unit',
                    value: row.unit,
                    items: JewelleryUnit.values,
                    labelBuilder: (unit) => unit.label,
                    onChanged: (unit) {
                      if (unit != null) ctrl.updateQuantityUnit(row.id, unit);
                    },
                  ),
                  if (row.unit == JewelleryUnit.packet)
                    _numberField(
                      label: 'Pieces per packet',
                      controller: _packetSizeCtrl,
                      onChanged: (value) =>
                          ctrl.updatePiecesPerPacket(row.id, value),
                      decimals: false,
                    ),
                  _dropdownField<StockSubCategory>(
                    label: AddStockStrings.lblSubCategory,
                    value: row.subCategory,
                    items: StockSubCategory.values,
                    labelBuilder: (value) => value.label,
                    onChanged: (value) {
                      if (value != null) {
                        ctrl.updateSubCategory(row.id, value);
                      }
                    },
                  ),
                  _textField(
                    label: AddStockStrings.lblDescription,
                    controller: _descriptionCtrl,
                    onChanged: (value) => ctrl.updateDescription(row.id, value),
                    hintText: AddStockStrings.hintDescription,
                    maxLines: 2,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _section(
                title: AddStockStrings.secCompliance,
                subtitle: AddStockStrings.descCompliance,
                icon: AddStockIcons.compliance,
                accent: AddStockColors.warning,
                width: constraints.maxWidth,
                children: [
                  _textField(
                    label: AddStockStrings.lblHuid,
                    controller: _huidCtrl,
                    onChanged: (value) => ctrl.updateHuid(row.id, value),
                    hintText: AddStockStrings.hintHuid,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                      LengthLimitingTextInputFormatter(6),
                    ],
                    textCapitalization: TextCapitalization.characters,
                  ),
                  _dropdownField<JewelleryHsn>(
                    label: AddStockStrings.lblHsnPreset,
                    value: _selectedHsn(row),
                    items: JewelleryHsn.values,
                    labelBuilder: (value) => value.label,
                    onChanged: (value) => ctrl.applyPresetHsn(row.id, value),
                  ),
                  _textField(
                    label: AddStockStrings.lblHsnCode,
                    controller: _hsnCtrl,
                    onChanged: (value) => ctrl.updateHsnCode(row.id, value),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _section(
                title: AddStockStrings.secMetalDetails,
                subtitle: AddStockStrings.descMetal,
                icon: AddStockIcons.metalDetails,
                accent: AddStockColors.accentPricing,
                width: constraints.maxWidth,
                children: [
                  _numberField(
                    label: AddStockStrings.lblGrossWeight,
                    controller: _grossCtrl,
                    onChanged: (value) => ctrl.updateGrossWeight(row.id, value),
                  ),
                  _numberField(
                    label: AddStockStrings.lblStoneWeight,
                    controller: _stoneWeightCtrl,
                    onChanged: (value) => ctrl.updateStoneWeight(row.id, value),
                  ),
                  _readOnlyField(
                    label: AddStockStrings.lblNetWeight,
                    value: '${row.netWeight.toStringAsFixed(3)} g',
                    note: AddStockStrings.netWeightNote,
                    accent: AddStockColors.success,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              _section(
                title: AddStockStrings.secStoneDetails,
                subtitle: AddStockStrings.descStone,
                icon: AddStockIcons.stoneDetails,
                accent: AddStockColors.accentStone,
                width: constraints.maxWidth,
                children: [
                  _dropdownField<StoneType>(
                    label: AddStockStrings.lblStoneType,
                    value: row.stoneType,
                    items: StoneType.values,
                    labelBuilder: (value) => value.label,
                    onChanged: (value) {
                      if (value != null) {
                        ctrl.updateStoneType(row.id, value);
                      }
                    },
                  ),
                  _numberField(
                    label: AddStockStrings.lblCarats,
                    controller: _caratCtrl,
                    onChanged: (value) => ctrl.updateStoneCarats(row.id, value),
                  ),
                  _numberField(
                    label: AddStockStrings.lblPieces,
                    controller: _piecesCtrl,
                    onChanged: (value) => ctrl.updateStonePieces(row.id, value),
                    decimals: false,
                  ),
                  _numberField(
                    label: AddStockStrings.lblStoneValue,
                    controller: _stoneValueCtrl,
                    onChanged: (value) => ctrl.updateStoneValue(row.id, value),
                    prefixText: 'Rs ',
                  ),
                ],
                footer: row.stoneType == StoneType.none
                    ? _infoStrip(
                        AddStockStrings.noteNoStone,
                        AddStockColors.accentStone,
                      )
                    : _infoStrip(
                        AddStockStrings.stoneValueNote,
                        AddStockColors.accentStone,
                      ),
              ),
              const SizedBox(height: 14),
              _section(
                title: AddStockStrings.secPricing,
                subtitle: AddStockStrings.descPricing,
                icon: AddStockIcons.pricing,
                accent: AddStockColors.warning,
                width: constraints.maxWidth,
                children: [
                  _numberField(
                    label: AddStockStrings.lblPurchaseRate,
                    controller: _rateCtrl,
                    onChanged: (value) =>
                        ctrl.updatePurchaseRate(row.id, value),
                    prefixText: 'Rs ',
                  ),
                  _numberField(
                    label: AddStockStrings.lblMakingCharges,
                    controller: _makingCtrl,
                    onChanged: (value) =>
                        ctrl.updateMakingCharges(row.id, value),
                    prefixText: 'Rs ',
                  ),
                  _dropdownField<MakingChargesType>(
                    label: AddStockStrings.lblMakingType,
                    value: row.makingChargesType,
                    items: MakingChargesType.values,
                    labelBuilder: (value) => value.label,
                    onChanged: (value) {
                      if (value != null) {
                        ctrl.updateMakingType(row.id, value);
                      }
                    },
                  ),
                  _numberField(
                    label: AddStockStrings.lblMrp,
                    controller: _mrpCtrl,
                    onChanged: (value) => ctrl.updateMrp(row.id, value),
                    prefixText: 'Rs ',
                  ),
                  _numberField(
                    label: AddStockStrings.lblGstRate,
                    controller: _gstCtrl,
                    onChanged: (value) => ctrl.updateGstRate(row.id, value),
                  ),
                ],
                footer: _pricingSummary(row),
              ),
              const SizedBox(height: 14),
              _section(
                title: AddStockStrings.secInventory,
                subtitle: AddStockStrings.descInventory,
                icon: AddStockIcons.inventoryMgmt,
                accent: const Color(0xFF2F7F75),
                width: constraints.maxWidth,
                children: [
                  _numberField(
                    label: 'Quantity (${row.unit.label})',
                    controller: _qtyCtrl,
                    onChanged: (value) => ctrl.updateQuantity(row.id, value),
                    decimals: false,
                  ),
                  _textField(
                    label: AddStockStrings.lblRackLocation,
                    controller: _locationCtrl,
                    onChanged: (value) => ctrl.updateLocation(row.id, value),
                    hintText: AddStockStrings.hintRack,
                  ),
                  if (!ctrl.sameForAll)
                    AddStockSupplierAutocomplete(
                      label: AddStockStrings.lblSupplierRow,
                      suppliers: ctrl.suppliers,
                      initialName: row.supplierName,
                      onSelected: (supplier) =>
                          ctrl.setRowSupplier(row.id, supplier),
                      onTextChanged: (value) =>
                          ctrl.setRowSupplierText(row.id, value),
                    )
                  else
                    _readOnlyField(
                      label: AddStockStrings.lblSupplier,
                      value: ctrl.sessionSupplierName.trim().isEmpty
                          ? 'Using batch-level supplier'
                          : ctrl.sessionSupplierName,
                      note:
                          'Toggle off "Same for all items" to override per row.',
                      accent: const Color(0xFF2F7F75),
                    ),
                ],
              ),
              if (error == null &&
                  row.mrp > 0 &&
                  row.costPrice > 0 &&
                  row.mrp < row.costPrice) ...[
                const SizedBox(height: 12),
                _infoStrip(
                  'MRP estimated cost se kam hai. Pricing ko recheck kar lena.',
                  AddStockColors.warning,
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
