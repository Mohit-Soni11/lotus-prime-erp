part of 'silver_item_model.dart';

extension _SilverItemModelQuantityRules on SilverItemModel {
  bool get _hasMeaningfulPiecesInput {
    final raw = piecesCtrl.text.trim();
    if (raw.isEmpty) {
      return false;
    }
    return enteredQuantity != 1;
  }

  void _fieldChanged() {
    _applySmartQuantityMode();
    _publishChange();
  }

  void _piecesFieldChanged() {
    syncHuidInputsWithPieces();
    _refreshFineRoundOff();
    _publishChange();
  }

  void _applySmartQuantityMode() {
    if (_quantityModeManuallySet) {
      return;
    }
    final inferred = SilverQuantityMode.infer(
      category: categoryLabel,
      itemName: itemName,
    );
    if (huidTrackingEnabled &&
        (inferred == SilverQuantityMode.packet ||
            inferred == SilverQuantityMode.lot)) {
      return;
    }
    if (quantityMode == inferred) {
      return;
    }
    quantityMode = inferred;
    quantityModeCtrl.text = inferred.shortCode;
    if (inferred == SilverQuantityMode.packet &&
        piecesPerPacketCtrl.text.trim().isEmpty) {
      piecesPerPacketCtrl.text = '2';
    }
    if (inferred != SilverQuantityMode.packet) {
      piecesPerPacketCtrl.clear();
    }
    syncHuidInputsWithPieces();
    _refreshFineRoundOff();
  }

  void _weightPurityFieldChanged() {
    _refreshFineRoundOff();
    _publishChange();
  }

  double _purityLabelToPercent(String rawPurity) {
    final value = rawPurity.trim().toUpperCase();
    if (value.isEmpty) {
      return 0.0;
    }

    final hallmarkMatch = RegExp(r'\b(999|925|800|700)\b').firstMatch(value);
    if (hallmarkMatch != null) {
      final code = double.tryParse(hallmarkMatch.group(1) ?? '');
      if (code != null) {
        return code / 10.0;
      }
    }

    final percentMatch = RegExp(r'(\d+(?:\.\d+)?)\s*%?').firstMatch(value);
    if (percentMatch != null) {
      final parsed = double.tryParse(percentMatch.group(1) ?? '');
      if (parsed != null) {
        return parsed > 100 ? parsed / 10.0 : parsed;
      }
    }

    return 0.0;
  }

  double _parseNumeric(String raw) {
    final normalized = raw.replaceAll(',', '').trim();
    return double.tryParse(normalized) ?? 0.0;
  }

  int _parseWholeNumber(String raw) {
    final normalized = raw.replaceAll(',', '').trim();
    return int.tryParse(normalized) ?? 0;
  }

  String _formatDecimal(double value, {int maxFraction = 2}) {
    final fixed = value.toStringAsFixed(maxFraction);
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  }
}
