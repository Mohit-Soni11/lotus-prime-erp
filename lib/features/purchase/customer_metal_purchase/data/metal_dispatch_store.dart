part of 'customer_metal_purchase_ledger_drift_repository.dart';

mixin _DispatchArchive on _MeltingWorkflow implements MetalDispatchStore {
  @override
  Future<List<MetalDispatch>> documents(String batch) async {
    await _prepareMelting();
    final rows = await _db.customSelect(
        'SELECT snapshot FROM metal_dispatch_documents WHERE batch_no=? ORDER BY id DESC',
        variables: [Variable.withString(batch)]).get();
    return rows
        .map((r) =>
            MetalDispatch.fromJson(jsonDecode(r.read<String>('snapshot'))))
        .toList();
  }

  @override
  Future<Uint8List> documentBytes(String number) async {
    final row = await _db.customSelect(
        'SELECT pdf FROM metal_dispatch_documents WHERE number=?',
        variables: [Variable.withString(number)]).getSingle();
    return row.read<Uint8List>('pdf');
  }
}
