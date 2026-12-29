import 'dart:convert';
import 'package:drift/drift.dart' show Variable, Uint8List;
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/data/customer_metal_purchase_ledger_drift_repository.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/domain/entities/customer_metal_purchase_entry.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/domain/entities/melting_batch.dart';
import 'package:lotus_erp/features/purchase/customer_metal_purchase/domain/entities/metal_dispatch.dart';

/// Recreate old records for archive and receipt compatibility tests only.
class LegacyMetalDispatch {
  final AppDatabase _db;
  final DriftCustomerMetalPurchaseLedgerRepository ledger;
  LegacyMetalDispatch(this._db, this.ledger);
  Future<MetalDispatch> seed(
      {required String metal,
      required DispatchDetails details,
      required Future<Uint8List> Function(MetalDispatch) render,
      List<CustomerMetalPurchaseEntry> entries = const [],
      MetalDispatch? previous}) async {
    // The ledger change, sequential number and exact printable copy commit together.
    return _db.transaction(() async {
      final String batch;
      final List<DispatchLine> lines;
      final int limit;
      final DateTime now;
      if (previous == null) {
        batch =
            await ledger.createMeltingBatch(metalType: metal, entries: entries);
        final sent = (await ledger.meltingBatches())
            .singleWhere((b) => b.number == batch);
        now = sent.dispatched;
        lines = entries.map(DispatchLine.fromEntry).toList();
        limit = lines.fold(0, (sum, e) => sum + e.grossMg);
        if (lines.any((e) => e.reference.trim().isEmpty)) {
          throw StateError('A source document is missing its reference.');
        }
      } else {
        batch = previous.batch;
        final current = (await ledger.meltingBatches())
            .singleWhere((b) => b.number == batch);
        final docs = await ledger.documents(batch);
        if (entries.isNotEmpty ||
            docs.isEmpty ||
            docs.first.number != previous.number ||
            current.stage != MeltingStage.sent ||
            current.metal != metal) {
          throw StateError(
              'This dispatch has changed. Reopen the current batch.');
        }
        now = DateTime.now();
        lines = docs.first.sources;
        limit = docs.first.details.weightMg;
      }
      final error = details.error(limitMg: limit, onward: previous != null);
      if (error != null) throw StateError(error);
      if (previous == null &&
          details.weightMg < lines.fold<int>(0, (sum, e) => sum + e.netMg)) {
        throw StateError(
            'Check the contents weight against the selected net weight.');
      }
      final year = now.month < 4 ? now.year - 1 : now.year;
      final last = await _db.customSelect(
          'SELECT COALESCE(MAX(seq),0) AS last_seq FROM metal_dispatch_documents WHERE fy=?',
          variables: [Variable.withInt(year)]).getSingle();
      final seq = last.read<int>('last_seq') + 1;
      final number =
          '${details.registered ? 'DC' : 'MN'}/${year % 100}-${((year + 1) % 100).toString().padLeft(2, '0')}/${seq.toString().padLeft(5, '0')}';
      if (number.length > 16) throw StateError('Document series exhausted.');
      final doc = MetalDispatch(
          batch: batch,
          number: number,
          metal: metal.toUpperCase(),
          issued: now,
          previous: previous?.number ?? '',
          details: details,
          sources: lines);
      final bytes = await render(doc);
      if (bytes.length < 5 ||
          ascii.decode(bytes.take(5).toList(), allowInvalid: true) != '%PDF-') {
        throw StateError('Could not generate the dispatch PDF.');
      }
      await _db.customStatement(
          'INSERT INTO metal_dispatch_documents (number,fy,seq,batch_no,snapshot,weight_mg,pdf) VALUES (?,?,?,?,?,?,?)',
          [
            number,
            year,
            seq,
            batch,
            jsonEncode(doc.toJson()),
            details.weightMg,
            bytes
          ]);
      return doc;
    });
  }
}
