import 'package:lotus_erp/core/feedback/app_notice.dart';
import 'package:flutter/material.dart';
import 'package:lotus_erp/core/tax/gst_jurisdiction.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/tax_gst/data/tax_gst_settings_repository.dart';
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
part 'tax_gst_hub_rates_and_codes.dart';

class TaxGstHubScreen extends StatefulWidget {
  const TaxGstHubScreen({super.key, this.database, this.shopSetupLoader});
  final AppDatabase? database;
  final Future<Map<String, dynamic>?> Function(String tenantId)?
      shopSetupLoader;

  @override
  State<TaxGstHubScreen> createState() => _TaxGstHubScreenState();
}

class _TaxGstHubScreenState extends State<TaxGstHubScreen> {
  late final _settings = TaxGstSettingsRepository(database: widget.database);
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
      final config = await _settings.fetchConfig();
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

      await _save(() => _settings.saveRegistrationFallback(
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
