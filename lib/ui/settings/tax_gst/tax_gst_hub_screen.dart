import 'package:lotus_erp/core/feedback/app_notice.dart';
import 'package:flutter/material.dart';
import 'package:lotus_erp/core/tax/gst_jurisdiction.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/tax_gst/domain/tax_gst_registration_details.dart';
import 'package:lotus_erp/models/setting/tax_gst/gst_slab_model.dart';
import 'package:lotus_erp/models/setting/tax_gst/hsn_code_model.dart';
import 'package:lotus_erp/repositories/setting/shop_setup/shop_session_manager.dart';
import 'package:lotus_erp/repositories/setting/shop_setup/shop_setup_repository.dart';
import 'package:lotus_erp/theme/settings/tax_gst/tax_gst_strings.dart';
import 'package:lotus_erp/ui/shared/lotus_module_app_bar.dart';

import 'widgets/tax_gst_dashboard_panel.dart';
import 'widgets/tax_gst_dialog_theme.dart';
import 'widgets/tax_gst_equal_height_card_pair.dart';
import 'widgets/tax_gst_hsn_card.dart';
import 'widgets/tax_gst_rate_card.dart';
import 'widgets/tax_gst_registration_card.dart';
import 'widgets/tax_gst_usage_dropdown.dart';

class TaxGstHubScreen extends StatefulWidget {
  const TaxGstHubScreen(
      {super.key, required this.database, this.shopSetupLoader});
  final AppDatabase database;
  final Future<Map<String, dynamic>?> Function(String tenantId)?
      shopSetupLoader;

  @override
  State<TaxGstHubScreen> createState() => _TaxGstHubScreenState();
}

class _TaxGstHubScreenState extends State<TaxGstHubScreen> {
  TaxGstConfigData? _config;
  TaxGstRegistrationDetails? _registration;
  List<GstSlabModel> _rates = const [];
  List<HsnCodeModel> _codes = const [];
  bool _loading = true;
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final tenantId = await ShopSessionManager.getPermanentTenantId();
      final payload = await (widget.shopSetupLoader ??
          ShopSetupRepository().fetchExistingSetup)(tenantId);
      final config = await widget.database.taxGstDao.fetchConfig();
      if (!mounted) return;
      setState(() {
        _config = config;
        _registration = TaxGstRegistrationDetails.resolve(payload, config);
        _rates = gstSlabListFromJson(config?.gstSlabsJson);
        _codes = hsnListFromJson(config?.hsnCodesJson);
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Tax & GST details could not be loaded.';
        _loading = false;
      });
    }
  }

  Future<void> _save(Future<void> Function() operation) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await operation();
      await _load();
      if (mounted) {
        AppNoticeMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tax & GST settings saved')),
        );
      }
    } catch (_) {
      if (mounted) {
        AppNoticeMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Could not save settings. Please retry.')),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _editRegistration() async {
    final current = _registration!;
    final fields = <String, String>{
      'registeredName': current.registeredName,
      'gstin': current.gstin,
      'registrationType': current.registrationType,
      'state': current.state,
      'stateCode': current.stateCode,
      'address': current.address,
    };
    final labels = <String, String>{
      'registeredName': 'Registered Name',
      'gstin': 'GSTIN',
      'registrationType': 'Registration Type',
      'state': 'State',
      'stateCode': 'State Code',
      'address': 'Registered Address',
    };
    final controllers = {
      for (final entry in fields.entries)
        entry.key: TextEditingController(text: entry.value)
    };
    final form = GlobalKey<FormState>();
    try {
      final confirmed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => TaxGstDialogTheme(
                  child: AlertDialog(
                title: const Text('GST Registration Details'),
                content: SizedBox(
                    width: 470,
                    child: Form(
                        key: form,
                        child: SingleChildScrollView(
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                            for (final key in fields.keys)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: TextFormField(
                                  controller: controllers[key],
                                  readOnly: current.isProfileField(key),
                                  decoration: InputDecoration(
                                    labelText: labels[key],
                                    border: const OutlineInputBorder(),
                                    helperText: current.isProfileField(key)
                                        ? 'Managed in Shop Profile'
                                        : null,
                                    suffixIcon: current.isProfileField(key)
                                        ? const Icon(Icons.lock_outline)
                                        : null,
                                  ),
                                  validator: (text) {
                                    if (current.isProfileField(key)) {
                                      return null;
                                    }
                                    final value = text?.trim() ?? '';
                                    if (key == 'gstin' &&
                                        value.isNotEmpty &&
                                        !GstJurisdictionResolver.validateGstin(
                                                value)
                                            .isValidFormat) {
                                      return 'Enter a valid GSTIN';
                                    }
                                    if (key == 'stateCode' &&
                                        value.isNotEmpty &&
                                        GstJurisdictionResolver
                                                .canonicalStateName(value)
                                            .isEmpty) {
                                      return 'Enter a valid GST state code';
                                    }
                                    return null;
                                  },
                                ),
                              ),
                          ]),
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
                      child: const Text('Save Details')),
                ],
              )));
      if (confirmed != true) return;
      String? value(String key) {
        if (!current.isProfileField(key)) return controllers[key]!.text.trim();
        return switch (key) {
          'registeredName' => _config?.legalName,
          'gstin' => _config?.gstin,
          'registrationType' => _config?.taxpayerType,
          'state' => _config?.registrationStateName,
          'stateCode' => _config?.stateCode,
          'address' => _config?.registrationAddress,
          _ => null,
        };
      }

      await _save(() => widget.database.taxGstDao.saveRegistrationFallback(
            legalName: value('registeredName'),
            gstin: value('gstin')?.toUpperCase(),
            taxpayerType: value('registrationType'),
            stateName: value('state'),
            stateCode: value('stateCode'),
            address: value('address'),
          ));
    } finally {
      for (final controller in controllers.values) {
        controller.dispose();
      }
    }
  }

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
      await _save(() =>
          widget.database.taxGstDao.saveSlabsOnly(gstSlabListToJson(next)));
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
    await _save(
        () => widget.database.taxGstDao.saveSlabsOnly(gstSlabListToJson(next)));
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
      await _save(
          () => widget.database.taxGstDao.saveHsnOnly(hsnListToJson(next)));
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
    await _save(
        () => widget.database.taxGstDao.saveHsnOnly(hsnListToJson(next)));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: TaxGstDashboardPalette.canvas,
        appBar: LotusModuleAppBar(
          onBack: () => Navigator.maybePop(context),
          icon: Icons.calculate_outlined,
          title: 'TAX & GST',
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(_error!),
                    TextButton(onPressed: _load, child: const Text('Retry')),
                  ]))
                : IgnorePointer(
                    ignoring: _saving,
                    child: LayoutBuilder(builder: (context, constraints) {
                      final wide = constraints.maxWidth >= 1050;
                      return SingleChildScrollView(
                          padding: const EdgeInsets.all(20),
                          child: Column(children: [
                            TaxGstRegistrationCard(
                                details: _registration!,
                                onEditMissing: _editRegistration),
                            const SizedBox(height: 20),
                            if (wide)
                              TaxGstEqualHeightCardPair(
                                left: TaxGstRateCard(
                                    rates: _rates,
                                    onAdd: () => _editRate(),
                                    onEdit: _editRate,
                                    onDelete: _deleteRate),
                                right: TaxGstHsnCard(
                                    codes: _codes,
                                    onAdd: _editHsn,
                                    onEdit: _editHsn,
                                    onDelete: _deleteHsn),
                              )
                            else
                              Column(children: [
                                TaxGstRateCard(
                                    rates: _rates,
                                    onAdd: () => _editRate(),
                                    onEdit: _editRate,
                                    onDelete: _deleteRate),
                                const SizedBox(height: 20),
                                TaxGstHsnCard(
                                    codes: _codes,
                                    onAdd: _editHsn,
                                    onEdit: _editHsn,
                                    onDelete: _deleteHsn),
                              ]),
                          ]));
                    })),
      );
}
