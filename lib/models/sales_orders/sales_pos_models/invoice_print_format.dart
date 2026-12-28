part of 'pos_invoice_model.dart';

enum PrintFormat {
  a4,
  thermal3inch,
  thermal2inch,
}

extension PrintFormatExt on PrintFormat {
  String get label {
    switch (this) {
      case PrintFormat.a4:
        return "A4 Tax Invoice";
      case PrintFormat.thermal3inch:
        return "80 mm Thermal Receipt";
      case PrintFormat.thermal2inch:
        return "57 mm Compact Receipt";
    }
  }

  String get subtitle {
    switch (this) {
      case PrintFormat.a4:
        return "210 x 297 mm - Full-detail statutory invoice";
      case PrintFormat.thermal3inch:
        return "80 mm roll - Standard counter printer";
      case PrintFormat.thermal2inch:
        return "57 mm roll - Compact receipt printer";
    }
  }

  IconData get icon {
    switch (this) {
      case PrintFormat.a4:
        return Icons.description_outlined;
      case PrintFormat.thermal3inch:
        return Icons.receipt_long_outlined;
      case PrintFormat.thermal2inch:
        return Icons.receipt_outlined;
    }
  }

  double get previewWidth {
    switch (this) {
      case PrintFormat.a4:
        return 420;
      case PrintFormat.thermal3inch:
        return 240;
      case PrintFormat.thermal2inch:
        return 180;
    }
  }
}
