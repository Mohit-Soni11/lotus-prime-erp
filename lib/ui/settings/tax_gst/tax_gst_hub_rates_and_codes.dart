part of 'tax_gst_hub_screen.dart';

extension _TaxGstHubRatesAndCodes on _TaxGstHubScreenState {
  Future<void> _editRate([GstSlabModel? rate]) async {
    final category = TextEditingController(text: rate?.category ?? '');
    final controller = TextEditingController(
        text: rate?.rate.replaceAll('%', '').trim() ?? '');
    final form = GlobalKey<FormState>();
    try {
      final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => TaxGstDialogTheme(
                  child: AlertDialog(
                title: Text(rate == null ? 'Add GST Rate' : 'Edit GST Rate'),
                content: SizedBox(
                  width: 420,
                  child: Form(
                      key: form,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextFormField(
                            controller: category,
                            readOnly: rate != null,
                            autofocus: rate == null,
                            decoration: const InputDecoration(
                                labelText: 'Billing Item'),
                            validator: (text) {
                              final name = text?.trim() ?? '';
                              if (name.isEmpty) return 'Enter an item category';
                              if (rate == null &&
                                  _rates.any((item) =>
                                      item.category.toLowerCase() ==
                                      name.toLowerCase())) {
                                return 'This category already exists';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: controller,
                            autofocus: rate != null,
                            keyboardType: const TextInputType.numberWithOptions(
                                decimal: true),
                            decoration: const InputDecoration(
                                labelText: 'GST Rate', suffixText: '%'),
                            validator: (text) {
                              final number =
                                  double.tryParse(text?.trim() ?? '');
                              return number == null ||
                                      number < 0 ||
                                      number > 100
                                  ? 'Enter a rate from 0 to 100'
                                  : null;
                            },
                          ),
                        ],
                      )),
                ),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(dialogContext, false),
                      child: const Text('Cancel')),
                  FilledButton(
                      onPressed: () {
                        if (form.currentState!.validate()) {
                          Navigator.pop(dialogContext, true);
                        }
                      },
                      child: const Text('Save Rate')),
                ],
              )));
      if (confirmed != true) return;
      final value = double.parse(controller.text.trim());
      final number =
          value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
      final next = [
        for (final item in _rates)
          item.category == rate?.category
              ? item.copyWith(rate: '$number%')
              : item,
        if (rate == null)
          GstSlabModel(category: category.text.trim(), rate: '$number%'),
      ];
      await _save(() => _settings.saveRates(next));
    } finally {
      category.dispose();
      controller.dispose();
    }
  }

  Future<void> _deleteRate(GstSlabModel rate) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => TaxGstDialogTheme(
          child: AlertDialog(
        title: const Text('Remove GST rate?'),
        content: Text('${rate.category} will be removed from billing rates.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Remove')),
        ],
      )),
    );
    if (confirmed != true) return;
    final next =
        _rates.where((item) => item.category != rate.category).toList();
    await _save(() => _settings.saveRates(next));
  }

  Future<void> _editHsn([HsnCodeModel? existing]) async {
    final fixedCategory = existing != null &&
        defaultHsnCodeModels().any(
          (item) => item.category == existing.category,
        );
    final category = TextEditingController(text: existing?.category ?? '');
    final code = TextEditingController(text: existing?.hsnCode ?? '');
    final form = GlobalKey<FormState>();
    var usage = existing?.appliesTo ?? TaxGstStrings.hsnAppliesProductSale;
    try {
      final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => TaxGstDialogTheme(
                  child: StatefulBuilder(
                builder: (context, update) => AlertDialog(
                  title: Text(existing == null
                      ? 'Add HSN / SAC Code'
                      : 'Edit HSN / SAC Code'),
                  content: SizedBox(
                      width: 420,
                      child: Form(
                          key: form,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextFormField(
                                  controller: category,
                                  readOnly: fixedCategory,
                                  decoration: InputDecoration(
                                      labelText: 'Item / Service',
                                      helperText: fixedCategory
                                          ? 'Default category'
                                          : null,
                                      border: const OutlineInputBorder()),
                                  validator: (text) =>
                                      (text?.trim().isEmpty ?? true)
                                          ? 'Enter a category'
                                          : null),
                              const SizedBox(height: 12),
                              TextFormField(
                                  controller: code,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                      labelText: 'HSN / SAC Code',
                                      border: OutlineInputBorder()),
                                  validator: (text) {
                                    final service = usage ==
                                        TaxGstStrings.hsnAppliesRepairService;
                                    final length = service ? 6 : 8;
                                    return RegExp('^\\d{$length}\$')
                                            .hasMatch(text?.trim() ?? '')
                                        ? null
                                        : 'Enter the full $length digit ${service ? 'SAC' : 'HSN'} code';
                                  }),
                              const SizedBox(height: 12),
                              TaxGstUsageDropdown(
                                value: usage,
                                onChanged: (value) =>
                                    update(() => usage = value),
                              ),
                            ],
                          ))),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(dialogContext, false),
                        child: const Text('Cancel')),
                    FilledButton(
                        onPressed: () {
                          if (form.currentState!.validate()) {
                            Navigator.pop(dialogContext, true);
                          }
                        },
                        child: const Text('Save Code')),
                  ],
                ),
              )));
      if (confirmed != true) return;
      final name = category.text.trim();
      if (_codes.any((item) =>
          item.isActive &&
          item != existing &&
          item.category.toLowerCase() == name.toLowerCase())) {
        if (mounted) {
          AppNoticeMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('This category already exists')),
          );
        }
        return;
      }
      final matchedRate = _rates
          .where((item) => item.category.toLowerCase() == name.toLowerCase())
          .firstOrNull;
      final target = existing ??
          _codes
              .where((item) =>
                  !item.isActive &&
                  item.category.toLowerCase() == name.toLowerCase())
              .firstOrNull;
      final updated = (target ?? HsnCodeModel.empty()).copyWith(
        category: name,
        hsnCode: code.text.trim(),
        appliesTo: usage,
        gstRate: matchedRate?.rate ?? target?.gstRate ?? '3%',
        displayCode: code.text.trim(),
        isActive: true,
      );
      final next = [
        for (final item in _codes) item == target ? updated : item,
        if (target == null) updated
      ];
      await _save(() => _settings.saveCodes(next));
    } finally {
      category.dispose();
      code.dispose();
    }
  }

  Future<void> _deleteHsn(HsnCodeModel code) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => TaxGstDialogTheme(
                child: AlertDialog(
              title: const Text('Remove classification?'),
              content: Text(
                  '${code.category} will no longer be available for new invoices.'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: const Text('Cancel')),
                TextButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: const Text('Remove')),
              ],
            )));
    if (confirmed != true) return;
    final next = [
      for (final item in _codes)
        item == code ? item.copyWith(isActive: false) : item
    ];
    await _save(() => _settings.saveCodes(next));
  }
}
