part of 'silver_item_row.dart';

extension _SilverItemRowItemFields on _SilverItemRowState {
  Widget _buildQuantityFields() {
    final isPacket = widget.model.quantityMode == SilverQuantityMode.packet;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            _QuantityModeButton(model: widget.model),
            const SizedBox(width: 4),
            Expanded(
              child: _SilverTextField(
                controller: widget.model.piecesCtrl,
                focusNode: widget.model.piecesFocus,
                hint: widget.model.quantityInputHint,
                isNumber: true,
                allowDecimal: false,
                textAlign: TextAlign.center,
                textInputAction: TextInputAction.next,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                onSubmitted: (_) => isPacket
                    ? widget.model.piecesPerPacketFocus.requestFocus()
                    : widget.model.huidFocusNodes.first.requestFocus(),
              ),
            ),
          ],
        ),
        if (isPacket) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: _SilverTextField(
                  controller: widget.model.piecesPerPacketCtrl,
                  focusNode: widget.model.piecesPerPacketFocus,
                  hint: 'PCS / PACK',
                  isNumber: true,
                  allowDecimal: false,
                  textAlign: TextAlign.center,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(3),
                  ],
                  onSubmitted: (_) =>
                      widget.model.huidFocusNodes.first.requestFocus(),
                ),
              ),
              const SizedBox(width: 4),
              Tooltip(
                message: 'Total pieces = packets x pieces per packet.',
                waitDuration: const Duration(milliseconds: 400),
                child: _QuantityTotalBadge(value: '${widget.model.pieces}'),
              ),
            ],
          ),
        ],
      ],
    );
  }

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
                        child: _SilverTextField(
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

  Widget _buildBulkHuidState() {
    return Container(
      height: _invoiceFieldHeight,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      alignment: Alignment.centerLeft,
      decoration: BoxDecoration(
        color: SilverStockColors.inputBg,
        borderRadius: BorderRadius.circular(_invoiceFieldRadius),
        border: Border.all(
          color: SilverStockColors.cardBorder,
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
          color: SilverStockColors.textMuted,
        ),
      ),
    );
  }

  Widget _buildCategoryField() {
    return _SilverPopupField(
      controller: widget.model.categoryCtrl,
      focusNode: widget.model.categoryFocus,
      hint: 'Item type',
      popupItems: SilverItemModel.categoryPresets,
      onSelected: (value) {
        if (value == 'Other') {
          if (SilverItemModel.categoryPresets.contains(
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

  Widget _buildCompanyField() {
    return _SilverPopupField(
      controller: widget.model.companyCtrl,
      focusNode: widget.model.companyFocus,
      hint: 'Company',
      popupItems: SilverItemModel.companyPresets,
      onSelected: (value) {
        if (value == 'Custom') {
          if (SilverItemModel.companyPresets.contains(
            widget.model.companyCtrl.text.trim(),
          )) {
            widget.model.companyCtrl.clear();
          }
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              widget.model.companyFocus.requestFocus();
            }
          });
          return;
        }

        _setText(widget.model.companyCtrl, value);
        widget.model.categoryFocus.requestFocus();
      },
      textInputAction: TextInputAction.next,
      onSubmitted: (_) => widget.model.categoryFocus.requestFocus(),
    );
  }

  Widget _buildSegmentField() {
    return _SilverPopupField(
      controller: widget.model.segmentCtrl,
      focusNode: widget.model.segmentFocus,
      hint: 'Segment',
      popupItems: SilverItemModel.segmentPresets,
      onSelected: (value) {
        if (value == 'Custom') {
          if (SilverItemModel.segmentPresets.contains(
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
