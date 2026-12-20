part of '../new_girvi_screen.dart';

class _PledgedItemDraft {
  _PledgedItemDraft({
    required this.serialNo,
    required this.onChanged,
  }) {
    customPurityCtrl.text = purity.shortLabel;
    for (final controller in [
      descriptionCtrl,
      piecesCtrl,
      huidCtrl,
      grossCtrl,
      lessCtrl,
      customPurityCtrl,
    ]) {
      controller.addListener(_notifyChanged);
    }
  }

  int serialNo;
  final VoidCallback onChanged;

  final descriptionCtrl = TextEditingController();
  final piecesCtrl = TextEditingController(text: '1');
  final huidCtrl = TextEditingController();
  final grossCtrl = TextEditingController();
  final lessCtrl = TextEditingController();
  final customPurityCtrl = TextEditingController();

  final descriptionFocus = FocusNode();
  final piecesFocus = FocusNode();
  final huidFocus = FocusNode();
  final grossFocus = FocusNode();
  final lessFocus = FocusNode();
  final customPurityFocus = FocusNode();

  MetalType metalType = MetalType.gold;
  MetalPurity purity = MetalPurity.k22;
  final List<String> photoPaths = [];

  int get itemCount => (int.tryParse(piecesCtrl.text.trim()) ?? 1).clamp(1, 99);
  double get grossWeight => double.tryParse(grossCtrl.text) ?? 0.0;
  double get lessWeight => double.tryParse(lessCtrl.text) ?? 0.0;
  double get netWeight =>
      (grossWeight - lessWeight).clamp(0.0, double.infinity);
  double get entryPurityFactor => _entryPurityFactorFor(this);
  List<String> get validPhotoPaths => photoPaths
      .where((path) => path.isNotEmpty && File(path).existsSync())
      .toList();
  bool get hasPhoto => validPhotoPaths.isNotEmpty;
  int get photoCount => validPhotoPaths.length;

  String get purityLabel {
    final custom = customPurityCtrl.text.trim();
    if (purity == MetalPurity.other && custom.isNotEmpty) return custom;
    return purity.shortLabel;
  }

  void setMetalType(MetalType value) {
    metalType = value;
    final options = _purityOptionsForMetal(value);
    if (!options.contains(purity)) {
      purity = _defaultPurityForMetal(value);
    }
    _syncPurityText();
    _notifyChanged();
  }

  void setPurity(MetalPurity value) {
    purity = value;
    _syncPurityText();
    _notifyChanged();
  }

  void setPurityText(String value) {
    final matched = _matchPurityText(metalType, value);
    purity = matched ?? MetalPurity.other;
    _notifyChanged();
  }

  void setItemCount(int value) {
    piecesCtrl.text = value.clamp(1, 99).toString();
    _notifyChanged();
  }

  void _notifyChanged() => onChanged();

  void _syncPurityText() {
    if (purity == MetalPurity.other) {
      if (_isKnownPurityText(customPurityCtrl.text)) {
        customPurityCtrl.clear();
      }
      return;
    }
    customPurityCtrl.text = purity.shortLabel;
    customPurityCtrl.selection = TextSelection.collapsed(
      offset: customPurityCtrl.text.length,
    );
  }

  void dispose() {
    for (final controller in [
      descriptionCtrl,
      piecesCtrl,
      huidCtrl,
      grossCtrl,
      lessCtrl,
      customPurityCtrl,
    ]) {
      controller.removeListener(_notifyChanged);
      controller.dispose();
    }
    for (final focus in [
      descriptionFocus,
      piecesFocus,
      huidFocus,
      grossFocus,
      lessFocus,
      customPurityFocus,
    ]) {
      focus.dispose();
    }
  }
}

List<MetalPurity> _purityOptionsForMetal(MetalType metalType) {
  switch (metalType) {
    case MetalType.gold:
      return const [
        MetalPurity.k24,
        MetalPurity.k22,
        MetalPurity.k20,
        MetalPurity.k18,
        MetalPurity.k14,
        MetalPurity.other,
      ];
    case MetalType.silver:
      return const [
        MetalPurity.s999,
        MetalPurity.s925,
        MetalPurity.s800,
        MetalPurity.other,
      ];
    case MetalType.diamond:
    case MetalType.platinum:
    case MetalType.mixed:
    case MetalType.other:
      return const [MetalPurity.other];
  }
}

MetalPurity _defaultPurityForMetal(MetalType metalType) {
  switch (metalType) {
    case MetalType.gold:
      return MetalPurity.k22;
    case MetalType.silver:
      return MetalPurity.s925;
    case MetalType.diamond:
    case MetalType.platinum:
    case MetalType.mixed:
    case MetalType.other:
      return MetalPurity.other;
  }
}

MetalPurity? _matchPurityText(MetalType metalType, String value) {
  final normalized = value.trim().toUpperCase();
  if (normalized.isEmpty) return null;
  for (final purity in _purityOptionsForMetal(metalType)) {
    if (purity == MetalPurity.other) continue;
    if (purity.displayName.toUpperCase() == normalized ||
        purity.shortLabel.toUpperCase() == normalized ||
        purity.legacyValues
            .any((legacy) => legacy.toUpperCase() == normalized)) {
      return purity;
    }
  }
  return null;
}

bool _isKnownPurityText(String value) {
  final normalized = value.trim().toUpperCase();
  if (normalized.isEmpty) return false;
  return MetalPurity.values.any(
    (purity) =>
        purity != MetalPurity.other &&
        (purity.displayName.toUpperCase() == normalized ||
            purity.shortLabel.toUpperCase() == normalized ||
            purity.legacyValues
                .any((legacy) => legacy.toUpperCase() == normalized)),
  );
}

Color _pledgedMetalAccent(MetalType metalType) {
  switch (metalType) {
    case MetalType.gold:
      return GirviColors.brandGold;
    case MetalType.silver:
      return GirviColors.textMuted;
    case MetalType.diamond:
      return GirviColors.info;
    case MetalType.platinum:
      return GirviColors.purple;
    case MetalType.mixed:
      return GirviColors.warning;
    case MetalType.other:
      return GirviColors.textBody;
  }
}

double _entryPurityFactorFor(_PledgedItemDraft item) {
  if (item.purity != MetalPurity.other) return item.purity.fineness;

  final text = item.customPurityCtrl.text.trim().toUpperCase();
  if (text.isEmpty) return 1.0;

  final numberMatch = RegExp(r'(\d+(\.\d+)?)').firstMatch(text);
  final parsed = double.tryParse(numberMatch?.group(1) ?? '');
  if (parsed == null || parsed <= 0) return 1.0;

  if (text.contains('K')) return (parsed / 24).clamp(0.0, 1.0).toDouble();
  if (text.contains('%')) return (parsed / 100).clamp(0.0, 1.0).toDouble();
  if (parsed > 1 && parsed <= 24 && item.metalType == MetalType.gold) {
    return (parsed / 24).clamp(0.0, 1.0).toDouble();
  }
  if (parsed > 100) return (parsed / 1000).clamp(0.0, 1.0).toDouble();
  if (parsed > 1) return (parsed / 100).clamp(0.0, 1.0).toDouble();
  return parsed.clamp(0.0, 1.0).toDouble();
}
