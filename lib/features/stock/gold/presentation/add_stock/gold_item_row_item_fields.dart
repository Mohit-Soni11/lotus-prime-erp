part of 'gold_item_row.dart';

extension _GoldItemRowItemFields on _GoldItemRowState {
  Widget _buildHuidFields() {
    final controllers = widget.model.huidControllers;
    final focusNodes = widget.model.huidFocusNodes;
    final enabled = widget.model.huidTrackingEnabled;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _HuidTrackingSwitch(model: widget.model),
        const SizedBox(width: 4),
        Expanded(
          child: enabled
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var index = 0; index < controllers.length; index++)
                      Padding(
                        padding: EdgeInsets.only(
                          bottom: index == controllers.length - 1 ? 0 : 6,
                        ),
                        child: _GoldTextField(
                          controller: controllers[index],
                          focusNode: focusNodes[index],
                          hint: controllers.length == 1
                              ? 'HUID'
                              : 'HUID ${index + 1}',
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.next,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                              RegExp(r'[a-zA-Z0-9]'),
                            ),
                            LengthLimitingTextInputFormatter(6),
                          ],
                          onSubmitted: (_) => index == controllers.length - 1
                              ? widget.model.grossFocus.requestFocus()
                              : focusNodes[index + 1].requestFocus(),
                        ),
                      ),
                  ],
                )
              : _buildBulkHuidState(),
        ),
      ],
    );
  }

  Widget _buildQuantityFields() {
    final isPacket = widget.model.quantityUnit == GoldQuantityUnit.packet;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            _QuantityUnitButton(model: widget.model),
            const SizedBox(width: 6),
            Expanded(
              child: _GoldTextField(
                controller: widget.model.piecesCtrl,
                focusNode: widget.model.piecesFocus,
                hint: widget.model.quantityInputHint,
                isNumber: true,
                textAlign: TextAlign.center,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(3),
                ],
                onSubmitted: (_) => isPacket
                    ? widget.model.piecesPerPacketFocus.requestFocus()
                    : widget.model.grossFocus.requestFocus(),
              ),
            ),
          ],
        ),
        if (isPacket) ...[
          const SizedBox(height: 6),
          _GoldTextField(
            controller: widget.model.piecesPerPacketCtrl,
            focusNode: widget.model.piecesPerPacketFocus,
            hint: 'PCS / PACK',
            isNumber: true,
            textAlign: TextAlign.center,
            textInputAction: TextInputAction.next,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(3),
            ],
            onSubmitted: (_) => widget.model.grossFocus.requestFocus(),
          ),
        ],
      ],
    );
  }

  Widget _buildBulkHuidState() {
    return Container(
      height: _invoiceFieldHeight,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: GoldStockColors.inputBg,
        borderRadius: BorderRadius.circular(_invoiceFieldRadius),
        border: Border.all(
          color: GoldStockColors.cardBorder,
          width: 1.5,
        ),
      ),
      child: const Text(
        'Bulk stock',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w800,
          color: GoldStockColors.textMuted,
        ),
      ),
    );
  }

  Widget _buildCategoryField() {
    return _GoldPopupField(
      controller: widget.model.categoryCtrl,
      focusNode: widget.model.categoryFocus,
      hint: 'Item type',
      popupItems: GoldItemModel.categoryPresets,
      onSelected: (value) {
        if (value == 'Other') {
          if (GoldItemModel.categoryPresets.contains(
            widget.model.categoryCtrl.text.trim(),
          )) {
            widget.model.categoryCtrl.clear();
          }
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              widget.model.categoryFocus.requestFocus();
            }
          });
          return;
        }

        _setText(widget.model.categoryCtrl, value);
        widget.model.segmentFocus.requestFocus();
      },
      textInputAction: TextInputAction.next,
      onSubmitted: (_) => widget.model.segmentFocus.requestFocus(),
    );
  }

  Widget _buildSegmentField() {
    return _GoldPopupField(
      controller: widget.model.segmentCtrl,
      focusNode: widget.model.segmentFocus,
      hint: 'Segment',
      popupItems: GoldItemModel.segmentPresets,
      onSelected: (value) {
        if (value == 'Custom') {
          if (GoldItemModel.segmentPresets.contains(
            widget.model.segmentCtrl.text.trim(),
          )) {
            widget.model.segmentCtrl.clear();
          }
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              widget.model.segmentFocus.requestFocus();
            }
          });
          return;
        }

        _setText(widget.model.segmentCtrl, value);
        widget.model.itemNameFocus.requestFocus();
      },
      textInputAction: TextInputAction.next,
      onSubmitted: (_) => widget.model.itemNameFocus.requestFocus(),
    );
  }

  void _setText(TextEditingController controller, String value) {
    controller.text = value;
    controller.selection = TextSelection.fromPosition(
      TextPosition(offset: value.length),
    );
  }
}
