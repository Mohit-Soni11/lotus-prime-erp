import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lotus_erp/core/domain/units/jewellery_unit_resolver.dart';
import 'package:lotus_erp/features/stock/shared/application/add_stock_controller.dart';
import 'package:lotus_erp/features/stock/shared/domain/models/stock_item/stock_enums.dart';
import 'package:lotus_erp/theme/stock/add_stock/add_stock_theme.dart';
import 'add_stock_supplier_autocomplete.dart';
part 'add_stock_item_row_card_details.dart';
part 'add_stock_item_row_card_fields.dart';

class AddStockItemRowCard extends StatefulWidget {
  final int index;
  final StockRowEntry row;
  final AddStockController ctrl;

  const AddStockItemRowCard({
    super.key,
    required this.index,
    required this.row,
    required this.ctrl,
  });

  @override
  State<AddStockItemRowCard> createState() => _AddStockItemRowCardState();
}

class _AddStockItemRowCardState extends State<AddStockItemRowCard> {
  void _updateView(VoidCallback change) => setState(change);

  bool _expanded = true;

  late final TextEditingController _itemNameCtrl;
  late final TextEditingController _descriptionCtrl;
  late final TextEditingController _huidCtrl;
  late final TextEditingController _grossCtrl;
  late final TextEditingController _stoneWeightCtrl;
  late final TextEditingController _stoneValueCtrl;
  late final TextEditingController _caratCtrl;
  late final TextEditingController _piecesCtrl;
  late final TextEditingController _rateCtrl;
  late final TextEditingController _makingCtrl;
  late final TextEditingController _mrpCtrl;
  late final TextEditingController _gstCtrl;
  late final TextEditingController _qtyCtrl;
  late final TextEditingController _packetSizeCtrl;
  late final TextEditingController _locationCtrl;
  late final TextEditingController _hsnCtrl;

  @override
  void initState() {
    super.initState();
    _itemNameCtrl = TextEditingController();
    _descriptionCtrl = TextEditingController();
    _huidCtrl = TextEditingController();
    _grossCtrl = TextEditingController();
    _stoneWeightCtrl = TextEditingController();
    _stoneValueCtrl = TextEditingController();
    _caratCtrl = TextEditingController();
    _piecesCtrl = TextEditingController();
    _rateCtrl = TextEditingController();
    _makingCtrl = TextEditingController();
    _mrpCtrl = TextEditingController();
    _gstCtrl = TextEditingController();
    _qtyCtrl = TextEditingController();
    _packetSizeCtrl = TextEditingController();
    _locationCtrl = TextEditingController();
    _hsnCtrl = TextEditingController();
    _syncControllers();
  }

  @override
  void didUpdateWidget(covariant AddStockItemRowCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncControllers();
  }

  @override
  void dispose() {
    _itemNameCtrl.dispose();
    _descriptionCtrl.dispose();
    _huidCtrl.dispose();
    _grossCtrl.dispose();
    _stoneWeightCtrl.dispose();
    _stoneValueCtrl.dispose();
    _caratCtrl.dispose();
    _piecesCtrl.dispose();
    _rateCtrl.dispose();
    _makingCtrl.dispose();
    _mrpCtrl.dispose();
    _gstCtrl.dispose();
    _qtyCtrl.dispose();
    _packetSizeCtrl.dispose();
    _locationCtrl.dispose();
    _hsnCtrl.dispose();
    super.dispose();
  }

  void _syncControllers() {
    final row = widget.row;
    _setIfNeeded(_itemNameCtrl, row.itemName);
    _setIfNeeded(_descriptionCtrl, row.description);
    _setIfNeeded(_huidCtrl, row.huid);
    _setIfNeeded(_grossCtrl, _decimalText(row.grossWeight));
    _setIfNeeded(_stoneWeightCtrl, _decimalText(row.stoneWeight));
    _setIfNeeded(_stoneValueCtrl, _decimalText(row.stoneValue));
    _setIfNeeded(_caratCtrl, _decimalText(row.stoneCarats));
    _setIfNeeded(_piecesCtrl, row.stonePieces == 0 ? '' : '${row.stonePieces}');
    _setIfNeeded(_rateCtrl, _decimalText(row.purchaseRate));
    _setIfNeeded(_makingCtrl, _decimalText(row.makingCharges));
    _setIfNeeded(_mrpCtrl, _decimalText(row.mrp));
    _setIfNeeded(_gstCtrl, _decimalText(row.gstRate));
    _setIfNeeded(_qtyCtrl, row.quantity == 1 ? '1' : '${row.quantity}');
    _setIfNeeded(_packetSizeCtrl,
        row.piecesPerPacket < 1 ? '' : '${row.piecesPerPacket}');
    _setIfNeeded(_locationCtrl, row.location);
    _setIfNeeded(_hsnCtrl, row.hsnCode);
  }

  void _setIfNeeded(TextEditingController controller, String value) {
    if (controller.text != value) {
      controller.text = value;
    }
  }

  String _decimalText(double value) {
    if (value == 0) {
      return '';
    }
    return value % 1 == 0 ? value.toStringAsFixed(0) : value.toString();
  }

  JewelleryHsn? _selectedHsn(StockRowEntry row) {
    for (final hsn in JewelleryHsn.values) {
      if (hsn.code == row.hsnCode) {
        return hsn;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final ctrl = widget.ctrl;
    final error = ctrl.validateRow(row);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: AddStockColors.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: error != null
              ? AddStockColors.danger.withValues(alpha: 0.45)
              : AddStockColors.cardBorder,
        ),
        boxShadow: const [
          BoxShadow(
            color: AddStockColors.shadowLight,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildHeader(row, ctrl, error),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox.shrink(),
            secondChild: _buildBody(row, ctrl, error),
          ),
        ],
      ),
    );
  }
}
