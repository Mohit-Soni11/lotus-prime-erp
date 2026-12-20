part of 'pos_sale_item_row.dart';

extension _PosSaleItemRowMetalAndWeight on _PosSaleItemRowState {
  Widget _buildSNo(int number, Color metalColor) {
    return Center(
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: metalColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: metalColor.withValues(alpha: 0.35)),
        ),
        child: Text(
          '$number',
          style: TextStyle(
              fontSize: SalesPosStyles.fontBody,
              fontWeight: FontWeight.w900,
              color: metalColor,
              fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ),
    );
  }

  Widget _buildMetalDropdown(Color metalColor) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: metalColor.withValues(alpha: 0.10),
        border: Border.all(color: metalColor.withValues(alpha: 0.40)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<MetalType>(
          value: widget.item.metal,
          isExpanded: true,
          icon: Icon(SalesPosIcons.dropdownArrow, color: metalColor, size: 22),
          style: SalesPosStyles.inputText.copyWith(
              fontFamily: 'Segoe UI',
              color: metalColor,
              fontSize: SalesPosStyles.fontBody),
          dropdownColor: SalesPosColors.bodyPanelBg,
          items: MetalType.values
              .map((type) => DropdownMenuItem<MetalType>(
                  value: type, child: Text(type.displayName)))
              .toList(),
          onChanged: (val) {
            if (val != null) _onMetalChanged(val);
          },
        ),
      ),
    );
  }

  Widget _buildPcsField(bool isWholesale) {
    return SizedBox(
      height: 38,
      child: Tooltip(
        message:
            '${widget.item.unitDisplayName} · Invoice: ${widget.item.invoiceUnitLabel}',
        waitDuration: const Duration(milliseconds: 400),
        child: TextFormField(
          controller: widget.item.pcsCtrl,
          focusNode: widget.item.pcsFocus,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          textInputAction: TextInputAction.next,
          onFieldSubmitted: (_) => isWholesale
              ? widget.item.grossFocus.requestFocus()
              : widget.item.huidFocus.requestFocus(),
          textAlign: TextAlign.center,
          style: SalesPosStyles.inputText.copyWith(
            color: SalesPosColors.bodyTextMain,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
          decoration: InputDecoration(
            hintText: '1',
            suffixIcon: PosInvoiceUnitEditor(
              item: widget.item,
              color: SalesPosColors.goldInk,
            ),
            suffixIconConstraints:
                const BoxConstraints(minWidth: 42, maxWidth: 48),
            hintStyle: SalesPosStyles.subTitleMuted.copyWith(
                color: SalesPosColors.bodyTextMain.withValues(alpha: 0.40)),
            contentPadding: const EdgeInsets.only(left: 8, right: 2),
            filled: true,
            fillColor: SalesPosColors.bodyBg,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                  color: SalesPosColors.bodyBorder, width: 1.5),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide:
                  const BorderSide(color: SalesPosColors.brandGold, width: 2.0),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLessField() {
    return Row(
      children: [
        Expanded(
          child: PosAtomicTextField(
            controller: widget.item.lessCtrl,
            hint: "0.000",
            isNumber: true,
          ),
        ),
        const SizedBox(width: 4),
        Tooltip(
          message: "Toggle: Total Less (Tot) / Less Per Piece (/pc)",
          waitDuration: const Duration(milliseconds: 400),
          child: InkWell(
            onTap: widget.item.toggleLessWeightType,
            borderRadius: BorderRadius.circular(6),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeInOut,
              width: 36,
              height: 38,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: SalesPosColors.brandGold.withValues(alpha: 0.12),
                border: Border.all(
                    color: SalesPosColors.brandGold.withValues(alpha: 0.40)),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                widget.item.isLessPerPiece ? "/pc" : "Tot",
                style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: SalesPosStyles.fontLabel,
                    color: SalesPosColors.goldInk),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTunchField(Color metalColor) {
    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: SalesPosColors.bodyBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: metalColor.withValues(alpha: 0.35)),
      ),
      child: TextFormField(
        controller: widget.item.purityCtrl,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textAlign: TextAlign.center,
        style: SalesPosStyles.inputText.copyWith(
          color: metalColor,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
        decoration: InputDecoration(
          border: InputBorder.none,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(vertical: 11),
          hintText: "Tunch",
          hintStyle: TextStyle(
              color: metalColor.withValues(alpha: 0.50),
              fontSize: SalesPosStyles.fontLabel,
              fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  Widget _buildPurityDropdown(Color metalColor) {
    final purities = _PurityData.forMetal(widget.item.metal);

    return Container(
      height: 38,
      decoration: BoxDecoration(
        color: SalesPosColors.bodyBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: metalColor.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: widget.item.purityCtrl,
              focusNode: widget.item.purityFocus,
              textInputAction: TextInputAction.next,
              onFieldSubmitted: (_) => widget.item.grossFocus.requestFocus(),
              textAlign: TextAlign.center,
              style: SalesPosStyles.inputText.copyWith(
                color: metalColor,
                fontSize: SalesPosStyles.fontBody,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              decoration: const InputDecoration(
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.only(left: 6, right: 2, bottom: 2),
              ),
              onChanged: _onPurityChanged,
            ),
          ),
          PopupMenuButton<String>(
            icon:
                Icon(SalesPosIcons.dropdownArrow, color: metalColor, size: 20),
            iconSize: 20,
            color: SalesPosColors.bodyPanelBg,
            position: PopupMenuPosition.under,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 34),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: const BorderSide(color: SalesPosColors.bodyBorder),
            ),
            onSelected: (String val) {
              _updateView(() {
                _selectedPurity = val;
                widget.item.purityCtrl.text = val;
                widget.item.purityCtrl.selection = TextSelection.fromPosition(
                    TextPosition(offset: val.length));
              });
              unawaited(
                widget.ctrl.applySaleItemMasterRate(
                  widget.item,
                  force: true,
                ),
              );
            },
            itemBuilder: (context) => purities
                .map((choice) => PopupMenuItem<String>(
                      value: choice,
                      height: 38,
                      child: Center(
                        child: Text(choice,
                            style: TextStyle(
                                color: metalColor,
                                fontWeight: FontWeight.w900,
                                fontSize: SalesPosStyles.fontBody)),
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildAutoCell(
      {required String value,
      required Color color,
      required TextAlign align,
      bool isBold = false}) {
    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment:
          align == TextAlign.center ? Alignment.center : Alignment.centerRight,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: align == TextAlign.center
            ? Alignment.center
            : Alignment.centerRight,
        child: Text(
          value,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.visible,
          textAlign: align,
          style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize:
                  isBold ? SalesPosStyles.fontValue : SalesPosStyles.fontInput,
              fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ),
    );
  }
}
