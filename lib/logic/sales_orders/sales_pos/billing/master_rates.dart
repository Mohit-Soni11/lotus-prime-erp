part of '../pos_billing_controller.dart';

extension _MasterRates on PosBillingController {
  // Retail silver uses a selling plan without writing that grade into the invoice.
  String? _saleRatePlan(SaleItemModel item) {
    final purity = item.purityCtrl.text.trim();
    if (billingMode != BillingMode.retail ||
        item.metal != MetalType.silver ||
        purity.isNotEmpty) {
      return purity;
    }
    final name = item.descCtrl.text.trim();
    final category = item.linkedStockCategory;
    if (name.isEmpty && category.isEmpty) return null;
    final label = '$name $category'.toLowerCase();
    final payal = label.contains('payal') ||
        label.contains('paayal') ||
        label.contains('anklet') ||
        label.contains('\u092a\u093e\u092f\u0932');
    return payal ? '700' : '925';
  }

  Future<void> _applySaleItemMasterRate(
    SaleItemModel item, {
    bool force = false,
  }) async {
    final metalSnapshot = item.metal;
    final plan = _saleRatePlan(item);
    final rateBeforeLookup = item.rateCtrl.text;
    final mode = billingMode;
    final quote = plan == null
        ? null
        : await _rateQuoteService.sellingQuote(
            metal: _rateMetalFromSales(metalSnapshot),
            purityLabel: plan,
          );

    if (_isDisposed ||
        !saleItems.contains(item) ||
        billingMode != mode ||
        item.rateCtrl.text != rateBeforeLookup ||
        item.metal != metalSnapshot ||
        _saleRatePlan(item) != plan) {
      return;
    }

    if (quote == null || !quote.hasRate) {
      if (force ||
          (mode == BillingMode.retail && metalSnapshot == MetalType.silver)) {
        item.clearMasterRateIfOwned();
        item.clearMasterMakingIfOwned();
      }
      return;
    }

    final changed = item.applyMasterRate(
      rate: quote.billingRate,
      sourceLabel: quote.rateSourceLabel,
      force: force,
    );

    if (billingMode == BillingMode.retail) {
      item.applyMasterMaking(
        makingPercent: quote.makingChargePercent,
        makingPerGram: quote.makingChargePerGram,
        sourceLabel: quote.rateSourceLabel,
      );
    }

    if (changed) {
      notifyListeners();
    }
  }

  Future<void> _applyTradeInMasterBuyRate(
    TradeInItemModel item, {
    bool force = false,
  }) async {
    final metalSnapshot = item.metal;
    final rateBeforeLookup = item.rateCtrl.text;
    final purityText = item.purityCtrl.text.trim();
    final purityPercent = item.purityPercent;
    final quote = await _rateQuoteService.buyingQuote(
      metal: _rateMetalFromSales(metalSnapshot),
      purityLabel: purityText.isEmpty ? null : purityText,
      purityPercent: purityText.isEmpty ? null : purityPercent,
    );

    if (_isDisposed ||
        !tradeInItems.contains(item) ||
        item.rateCtrl.text != rateBeforeLookup ||
        item.metal != metalSnapshot ||
        item.purityCtrl.text.trim() != purityText) {
      return;
    }

    if (quote == null || !quote.hasRate) {
      if (force) {
        item.clearMasterRateIfOwned();
      }
      return;
    }

    final changed = item.applyMasterRate(
      rate: quote.billingRate,
      sourceLabel: quote.rateSourceLabel,
      force: force,
    );
    if (changed) {
      notifyListeners();
    }
  }

  Future<void> _prefillWholesaleBhawFromMaster({bool force = false}) async {
    final quotes = await _rateQuoteService.defaultSellingQuotes();
    if (_isDisposed) return;
    _setBhawIfEmpty(
      goldBhawCtrl,
      _wholesaleBhawInput(quotes[MetalRateMetal.gold]),
      force: force,
    );
    _setBhawIfEmpty(
      silverBhawCtrl,
      _wholesaleBhawInput(quotes[MetalRateMetal.silver]),
      force: force,
    );
    _setBhawIfEmpty(
      platBhawCtrl,
      _wholesaleBhawInput(quotes[MetalRateMetal.platinum]),
      force: force,
    );
    _setBhawIfEmpty(
      diaBhawCtrl,
      _wholesaleBhawInput(quotes[MetalRateMetal.diamond]),
      force: force,
    );
  }

  void _setBhawIfEmpty(
    TextEditingController controller,
    double value, {
    bool force = false,
  }) {
    if (value <= 0) {
      return;
    }
    if (!force && controller.text.trim().isNotEmpty) {
      return;
    }
    final formatted = _formatRateInput(value);
    controller.text = formatted;
    controller.selection = TextSelection.collapsed(offset: formatted.length);
  }

  double _wholesaleBhawInput(MetalRateQuote? quote) {
    if (quote == null || !quote.hasRate) {
      return 0.0;
    }
    switch (quote.metal) {
      case MetalRateMetal.gold:
      case MetalRateMetal.platinum:
        return quote.ratePer10g;
      case MetalRateMetal.silver:
        return quote.marketRate;
      case MetalRateMetal.diamond:
        return quote.billingRate;
    }
  }

  MetalRateMetal _rateMetalFromSales(MetalType metal) {
    switch (metal) {
      case MetalType.gold:
        return MetalRateMetal.gold;
      case MetalType.silver:
        return MetalRateMetal.silver;
      case MetalType.platinum:
        return MetalRateMetal.platinum;
      case MetalType.diamond:
        return MetalRateMetal.diamond;
    }
  }

  String _formatRateInput(double value) {
    return PosNumberFormatter.compact(value);
  }
}
