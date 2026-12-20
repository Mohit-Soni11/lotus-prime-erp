part of 'silver_item_model.dart';

enum SilverQuantityMode {
  pieces('PIECES', 'PCS', 'Pieces', 1),
  packet('PACKET', 'PACK', 'Packet', 1),
  pair('PAIR', 'PAIR', 'Pair', 2),
  set('SET', 'SET', 'Set', 1),
  lot('LOT', 'LOT', 'Lot', 1);

  final String modeCode;
  final String shortCode;
  final String label;
  final int stockPiecesPerUnit;

  const SilverQuantityMode(
    this.modeCode,
    this.shortCode,
    this.label,
    this.stockPiecesPerUnit,
  );

  static SilverQuantityMode infer({
    required String category,
    required String itemName,
  }) {
    return switch (JewelleryUnitResolver.infer(
      category: category,
      itemName: itemName,
    )) {
      JewelleryUnit.pair => SilverQuantityMode.pair,
      JewelleryUnit.set => SilverQuantityMode.set,
      JewelleryUnit.packet => SilverQuantityMode.packet,
      JewelleryUnit.lot => SilverQuantityMode.lot,
      JewelleryUnit.pieces => SilverQuantityMode.pieces,
    };
  }
}
