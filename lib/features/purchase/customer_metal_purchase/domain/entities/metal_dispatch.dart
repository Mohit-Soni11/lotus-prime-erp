import 'dart:typed_data';
import 'package:lotus_erp/core/tax/gst_jurisdiction.dart';
import 'customer_metal_purchase_entry.dart';

/// The original source lines stay attached even when the next leg carries a
/// single melted piece. Only the current physical goods go on the challan.
class DispatchLine {
  final String source, reference, description;
  final int id, documentId, grossMg, netMg, paise;
  final DateTime date;
  DispatchLine.fromEntry(CustomerMetalPurchaseEntry e)
      : source = e.source,
        reference = e.referenceNo,
        description = e.itemDescription,
        id = e.id,
        documentId = e.sourceDocumentId,
        date = e.date,
        grossMg = (e.grossWeight * 1000).round(),
        netMg = (e.netWeight * 1000).round(),
        paise = (e.amount * 100).round();
  DispatchLine.fromJson(Map<String, dynamic> j)
      : source = j['source'],
        reference = j['ref'],
        description = j['item'],
        id = j['id'],
        documentId = j['doc'],
        date = DateTime.parse(j['date']),
        grossMg = j['gross'],
        netMg = j['net'],
        paise = j['paise'];
  Map<String, dynamic> toJson() => {
        'source': source,
        'ref': reference,
        'item': description,
        'id': id,
        'doc': documentId,
        'date': date.toIso8601String(),
        'gross': grossMg,
        'net': netMg,
        'paise': paise
      };
}

class DispatchDetails {
  final Map<String, String> fields;
  DispatchDetails(Map<String, String> values)
      : fields = Map.unmodifiable(values.map((k, v) => MapEntry(k, v.trim())));
  String operator [](String key) => fields[key] ?? '';
  static const purposes = [
    'Melting & testing',
    'Purity testing',
    'Refining',
    'Jewellery job work',
    'Re-testing'
  ];
  static const modes = [
    'On foot',
    'Auto / taxi',
    'Bike',
    'Car',
    'Public transport',
    'Other'
  ];
  static const carriers = ['Self', 'Employee', 'Transporter'];
  static const checks = [
    'Not required after review',
    'Required - carry separately',
    'Already generated'
  ];
  static String state(String code) =>
      GstJurisdictionResolver.canonicalStateName(code);
  bool get interstate => this['fromState'] != this['toState'];
  bool get registered => this['shopGst'].isNotEmpty;
  int get weightMg => ((double.tryParse(this['weight']) ?? 0) * 1000).round();
  int get valuePaise => ((double.tryParse(this['value']) ?? 0) * 100).round();
  String get title => registered ? 'Delivery Challan' : 'Metal Movement Note';
  String get origin =>
      this['origin'].isEmpty ? this['shopAddress'] : this['origin'];
  // A shop without a GSTIN can record custody without declaring a tax
  // classification, transport mode or the processor's registration status.
  bool get isMovementNote =>
      !registered && this['documentKind'] == 'movementNote';
  Map<String, String> get missingFields {
    if (isMovementNote) {
      return {
        if (this['shop'].isEmpty) 'shop': 'Shop name',
        if (this['shopAddress'].isEmpty) 'shopAddress': 'Shop address',
        if (this['mint'].isEmpty) 'mint': 'Mint name',
        if (this['address'].isEmpty) 'address': 'Mint address',
        if (this['weight'].isEmpty) 'weight': 'Packet weight',
      };
    }
    final labels = <String, String>{
      'shop': 'Business name',
      'shopAddress': 'Shop address',
      'shopState': 'Shop state',
      if (this['shopUnregistered'] != 'yes')
        'shopGst': 'Shop GSTIN or unregistered status',
      'mint': 'Mint name',
      'address': 'Mint address',
      'toState': 'Mint state',
      if (this['mintUnregistered'] != 'yes')
        'mintGst': 'Mint GSTIN or unregistered status',
      if (interstate &&
          this['toState'].isNotEmpty &&
          this['fromState'].isNotEmpty)
        'place': 'Place of supply',
      'purpose': 'Purpose',
      'description': 'Metal description',
      'hsn': 'HSN code',
      'value': 'Challan value',
      'weight': 'Packet weight',
      'carrier': 'Carrier',
      'carrierName': 'Carrier name',
      'mode': 'Travel mode',
      'check': 'E-way bill review',
      if (this['check'] == checks.first) 'basis': 'E-way bill reason',
      if (this['check'] == checks.last) 'ewb': 'E-way bill number',
    };
    labels.removeWhere((key, _) => this[key].isNotEmpty);
    return labels;
  }

  String? error({required int limitMg, required bool onward}) {
    final missing = missingFields;
    if (missing.isNotEmpty) {
      return 'Please complete ${missing.values.join(', ')}.';
    }
    if (!RegExp(r'^\d{1,9}(?:\.\d{1,3})?$').hasMatch(this['weight']) ||
        weightMg <= 0 ||
        weightMg > limitMg) {
      return 'Check the packet contents weight against the available metal.';
    }
    if (isMovementNote) {
      if (onward && this['origin'].isEmpty) {
        return 'The previous mint address is missing.';
      }
      if (!onward && this['origin'].isNotEmpty) {
        return 'The first trip must start from the shop.';
      }
      return null;
    }
    for (final key in ['shopState', 'toState', 'fromState']) {
      if (state(this[key]).isEmpty) {
        return 'Select valid states for both parties and the dispatch location.';
      }
    }
    for (final prefix in ['shop', 'mint']) {
      final gst = this['${prefix}Gst'];
      if (gst.isEmpty) {
        if (this['${prefix}Unregistered'] != 'yes') {
          return 'Enter the GSTIN or confirm the unregistered status.';
        }
      } else {
        final result = GstJurisdictionResolver.validateGstin(gst);
        if (!result.isValidFormat ||
            result.stateCode !=
                this[prefix == 'shop' ? 'shopState' : 'toState']) {
          return 'Check the GSTIN format and state for the $prefix.';
        }
      }
    }
    if (!onward &&
        (this['fromState'] != this['shopState'] || this['origin'].isNotEmpty)) {
      return 'The first trip must start from the shop.';
    }
    if (onward && (this['origin'].isEmpty || this['report'].isEmpty)) {
      return 'Enter the actual pickup address and previous report or handover reference.';
    }
    if (!RegExp(r'^71(?:\d{2}){1,3}$').hasMatch(this['hsn'])) {
      return 'Enter a reviewed Chapter 71 HSN (4, 6 or 8 digits).';
    }
    if (!RegExp(r'^\d{1,12}(?:\.\d{1,2})?$').hasMatch(this['value']) ||
        valuePaise <= 0) {
      return 'Enter the actual positive challan value in rupees.';
    }
    if (!purposes.contains(this['purpose']) ||
        !modes.contains(this['mode']) ||
        !carriers.contains(this['carrier'])) {
      return 'Choose the purpose, carrier and travel mode.';
    }
    if (interstate && this['place'].isEmpty) {
      return 'Enter the place of supply for interstate movement.';
    }
    if (!checks.contains(this['check'])) {
      return 'Review the e-way bill requirement for the goods and route.';
    }
    if (this['check'] == checks.last &&
        !RegExp(r'^\d{12}$').hasMatch(this['ewb'])) {
      return 'Enter the 12-digit e-way bill number.';
    }
    if (this['check'] == checks.first && this['basis'].isEmpty) {
      return 'Record the basis for the e-way bill decision.';
    }
    return null;
  }
}

class MetalDispatch {
  final String batch, number, metal, previous;
  final DateTime issued;
  final int layoutVersion;
  final DispatchDetails details;
  final List<DispatchLine> sources;
  const MetalDispatch(
      {this.layoutVersion = 2,
      required this.batch,
      required this.number,
      required this.metal,
      required this.previous,
      required this.issued,
      required this.details,
      required this.sources});
  Map<String, dynamic> toJson() => {
        'layoutVersion': layoutVersion,
        'batch': batch,
        'number': number,
        'metal': metal,
        'previous': previous,
        'issued': issued.toIso8601String(),
        'fields': details.fields,
        'sources': sources.map((e) => e.toJson()).toList()
      };
  factory MetalDispatch.fromJson(Map<String, dynamic> j) => MetalDispatch(
      layoutVersion: j['layoutVersion'] as int? ?? 1,
      batch: j['batch'],
      number: j['number'],
      metal: j['metal'],
      previous: j['previous'],
      issued: DateTime.parse(j['issued']),
      details: DispatchDetails(Map<String, String>.from(j['fields'])),
      sources:
          (j['sources'] as List).map((e) => DispatchLine.fromJson(e)).toList());
}

/// Read-only access to documents saved by older versions.
abstract interface class MetalDispatchStore {
  Future<List<MetalDispatch>> documents(String batch);
  Future<Uint8List> documentBytes(String number);
}
