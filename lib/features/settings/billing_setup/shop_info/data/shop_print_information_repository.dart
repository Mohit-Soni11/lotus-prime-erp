import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/tax_gst/domain/tax_gst_registration_details.dart';
import 'package:lotus_erp/features/settings/billing_setup/shop_info/domain/shop_print_information.dart';
import 'package:lotus_erp/repositories/setting/shop_setup/shop_session_manager.dart';
import 'package:lotus_erp/repositories/setting/shop_setup/shop_setup_repository.dart';

class ShopPrintInformationRepository {
  static const int _enabledFieldsVersion = 2;
  static const String _newDefaultFieldId = 'owner_mobile';
  static const String _preferencePrefix =
      'billing_setup.shop_print_information.enabled_fields';

  final Future<Map<String, dynamic>?> Function(String tenantId)
      _shopSetupLoader;
  final AppDatabase _db;

  ShopPrintInformationRepository({
    ShopSetupRepository? shopSetupRepository,
    Future<Map<String, dynamic>?> Function(String tenantId)? shopSetupLoader,
    AppDatabase? db,
  })  : _shopSetupLoader = shopSetupLoader ??
            (shopSetupRepository ?? ShopSetupRepository()).fetchExistingSetup,
        _db = db ?? AppDatabase();

  Future<ShopPrintInformationState> load() async {
    final result = await _loadStateAndPayload();
    return result.state;
  }

  Future<ShopPrintDocumentProfile> loadDocumentProfile() async {
    final result = await _loadStateAndPayload();
    return ShopPrintDocumentProfile.fromState(result.state, result.payload);
  }

  Future<ShopPrintDocumentProfile> buildDocumentProfile(
    ShopPrintInformationState state,
  ) async {
    final payload = await _effectivePayload(
      await _shopSetupLoader(state.tenantId),
    );
    return ShopPrintDocumentProfile.fromState(state, payload);
  }

  Future<_ShopPrintLoadResult> _loadStateAndPayload() async {
    final tenantId = await ShopSessionManager.getPermanentTenantId();
    final payload = await _effectivePayload(await _shopSetupLoader(tenantId));
    final fields = ShopPrintInformationCatalog.fromPayload(payload);
    final enabledIds = await _loadEnabledFieldIds(
      tenantId: tenantId,
      fields: fields,
    );

    return _ShopPrintLoadResult(
      payload: payload,
      state: ShopPrintInformationState(
        tenantId: tenantId,
        fields: fields,
        enabledFieldIds: enabledIds,
      ),
    );
  }

  Future<Map<String, dynamic>?> _effectivePayload(
    Map<String, dynamic>? payload,
  ) async {
    bool missing(Object? value) {
      final text = value?.toString().trim().toLowerCase() ?? '';
      return text.isEmpty ||
          {'nil', 'null', 'n/a', 'na', 'none', 'not provided'}.contains(text);
    }

    TaxGstConfigData? config;
    try {
      config = await _db.taxGstDao.fetchConfig();
    } catch (_) {
      return payload;
    }
    if (config == null) return payload;
    final details = TaxGstRegistrationDetails.resolve(payload, config);
    final merged = Map<String, dynamic>.from(payload ?? const {});
    final basic = Map<String, dynamic>.from(
        merged['basic_info'] is Map ? merged['basic_info'] as Map : const {});
    final tax = Map<String, dynamic>.from(merged['tax_compliance'] is Map
        ? merged['tax_compliance'] as Map
        : const {});
    final address = Map<String, dynamic>.from(
        merged['address'] is Map ? merged['address'] as Map : const {});
    for (final key in ['legal_name', 'display_name', 'brand_display_name']) {
      if (missing(basic[key])) basic[key] = '';
    }
    for (final key in ['gstin', 'legal_name']) {
      if (missing(tax[key])) tax[key] = '';
    }
    for (final key in ['addr1', 'addr2', 'city', 'state', 'pincode']) {
      if (missing(address[key])) address[key] = '';
    }
    if (missing(basic['legal_name'])) {
      basic['legal_name'] = details.registeredName;
    }
    if (missing(tax['gstin'])) {
      tax['gstin'] = details.gstin;
    }
    if (missing(address['addr1']) &&
        missing(address['addr2']) &&
        missing(address['city']) &&
        missing(address['state']) &&
        missing(address['pincode'])) {
      address['addr1'] = details.address;
    }
    merged['basic_info'] = basic;
    merged['tax_compliance'] = tax;
    merged['address'] = address;
    return merged;
  }

  Future<void> save(ShopPrintInformationState state) async {
    await _saveEnabledFieldIds(
      tenantId: state.tenantId,
      configuredIds: state.configuredFieldIds,
      enabledFieldIds: state.enabledFieldIds,
    );
  }

  Future<Set<String>> _loadEnabledFieldIds({
    required String tenantId,
    required List<ShopPrintField> fields,
  }) async {
    await _db.ensureBillingSetupSchema();

    final existing = await (_db.select(_db.shopPrintInformationSettings)
          ..where((tbl) => tbl.tenantId.equals(tenantId))
          ..limit(1))
        .getSingleOrNull();

    if (existing != null) {
      final stored = _decodeEnabledFieldIds(existing.enabledFieldIdsJson);
      final enabled = _resolveEnabledIds(fields, stored?.ids);
      if (stored != null &&
          stored.isLegacy &&
          fields.any((field) =>
              field.id == _newDefaultFieldId && field.isConfigured)) {
        enabled.add(_newDefaultFieldId);
        await _saveEnabledFieldIds(
          tenantId: tenantId,
          configuredIds: {
            for (final field in fields)
              if (field.isConfigured) field.id,
          },
          enabledFieldIds: enabled,
        );
      }
      return enabled;
    }

    final prefs = await SharedPreferences.getInstance();
    final legacySaved = prefs.getStringList(_keyFor(tenantId));
    final enabledIds = _resolveEnabledIds(fields, legacySaved);
    if (legacySaved != null &&
        fields.any(
            (field) => field.id == _newDefaultFieldId && field.isConfigured)) {
      enabledIds.add(_newDefaultFieldId);
    }
    await _saveEnabledFieldIds(
      tenantId: tenantId,
      configuredIds: {
        for (final field in fields)
          if (field.isConfigured) field.id,
      },
      enabledFieldIds: enabledIds,
    );
    return enabledIds;
  }

  Future<void> _saveEnabledFieldIds({
    required String tenantId,
    required Set<String> configuredIds,
    required Set<String> enabledFieldIds,
  }) async {
    await _db.ensureBillingSetupSchema();

    final enabledIds = enabledFieldIds
        .where(configuredIds.contains)
        .toList(growable: false)
      ..sort();
    final payload = jsonEncode({
      'version': _enabledFieldsVersion,
      'enabled': enabledIds,
    });
    final existing = await (_db.select(_db.shopPrintInformationSettings)
          ..where((tbl) => tbl.tenantId.equals(tenantId))
          ..limit(1))
        .getSingleOrNull();
    final companion = ShopPrintInformationSettingsCompanion(
      tenantId: Value(tenantId),
      enabledFieldIdsJson: Value(payload),
      updatedAt: Value(DateTime.now()),
    );

    if (existing == null) {
      await _db.into(_db.shopPrintInformationSettings).insert(companion);
      return;
    }

    await (_db.update(_db.shopPrintInformationSettings)
          ..where((tbl) => tbl.id.equals(existing.id)))
        .write(companion);
  }

  _StoredEnabledFields? _decodeEnabledFieldIds(String payload) {
    try {
      final decoded = jsonDecode(payload);
      if (decoded is List) {
        return _StoredEnabledFields(
          ids: decoded.map((value) => value.toString()).toList(),
          isLegacy: true,
        );
      }
      if (decoded is Map && decoded['enabled'] is List) {
        final ids = decoded['enabled'] as List;
        return _StoredEnabledFields(
          ids: ids.map((value) => value.toString()).toList(),
          isLegacy: decoded['version'] != _enabledFieldsVersion,
        );
      }
    } catch (_) {}
    return null;
  }

  Set<String> _resolveEnabledIds(
    List<ShopPrintField> fields,
    List<String>? saved,
  ) {
    final configuredIds = {
      for (final field in fields)
        if (field.isConfigured) field.id,
    };

    if (saved == null) {
      return fields
          .where((field) => field.defaultEnabled && field.isConfigured)
          .map((field) => field.id)
          .toSet();
    }

    return saved.where(configuredIds.contains).toSet();
  }

  String _keyFor(String tenantId) => '$_preferencePrefix.$tenantId.v1';
}

class _StoredEnabledFields {
  final List<String> ids;
  final bool isLegacy;

  const _StoredEnabledFields({required this.ids, required this.isLegacy});
}

class _ShopPrintLoadResult {
  final Map<String, dynamic>? payload;
  final ShopPrintInformationState state;

  const _ShopPrintLoadResult({
    required this.payload,
    required this.state,
  });
}
