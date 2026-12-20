part of '../add_stock_controller.dart';

extension _MetalDefaults on StockCategory {
  List<String> get _purityOptions {
    switch (this) {
      case StockCategory.gold:
        return [
          '24KT (999)',
          '22KT (916)',
          '18KT (750)',
          '14KT (585)',
          '9KT (375)',
          'Custom',
        ];
      case StockCategory.silver:
        return ['999 (Pure)', '925 (Sterling)', '800', '700', 'Custom'];
      case StockCategory.platinum:
        return ['950 Platinum', '900 Platinum', '850 Platinum', 'Custom'];
      case StockCategory.diamond:
        return ['Solitaire', 'Studded', 'Fancy', 'Custom'];
      case StockCategory.antique:
      case StockCategory.other:
        return ['Standard', 'Custom'];
    }
  }

  String get _defaultHsnCode {
    switch (this) {
      case StockCategory.gold:
      case StockCategory.silver:
      case StockCategory.platinum:
        return JewelleryHsn.h7113.code;
      case StockCategory.diamond:
        return JewelleryHsn.h7116.code;
      case StockCategory.antique:
      case StockCategory.other:
        return JewelleryHsn.h7117.code;
    }
  }
}
