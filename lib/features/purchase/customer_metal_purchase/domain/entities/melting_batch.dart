// Weights are stored as milligrams. Purity is thousandths of one percent.
enum MeltingStage {
  sent('SENT', 'Sent for Melting'),
  received('RECEIVED', 'Melting Received'),
  closed('MELTED_CLOSED', 'Melted & Closed');

  const MeltingStage(this.code, this.label);
  final String code;
  final String label;
}

class MeltingBatch {
  const MeltingBatch({
    required this.number,
    required this.metal,
    required this.stage,
    required this.dispatched,
    required this.itemCount,
    required this.inputMg,
    required this.expectedFineMg,
    required this.references,
    this.hasArchivedDocuments = false,
    this.receivedMg,
    this.purityMilliPercent,
    this.receivedAt,
    this.closedAt,
    this.lotNumber,
    this.receiptNote,
    this.verificationNote,
  });
  final String number, metal, references;
  final MeltingStage stage;
  final bool hasArchivedDocuments;
  final int itemCount, inputMg;
  final int? expectedFineMg, receivedMg, purityMilliPercent;
  final DateTime dispatched;
  final DateTime? receivedAt, closedAt;
  final String? lotNumber, receiptNote, verificationNote;

  int? get weightLossMg => receivedMg == null ? null : inputMg - receivedMg!;
  int? get recoveredFineMg => receivedMg == null || purityMilliPercent == null
      ? null
      : fineMg(receivedMg!, purityMilliPercent!);
  int? get fineLossMg => expectedFineMg == null || recoveredFineMg == null
      ? null
      : expectedFineMg! - recoveredFineMg!;

  static int fineMg(int mg, int purity) => (mg * purity + 50000) ~/ 100000;
  static void validateReceipt(int inputMg, int mg, int purity) {
    if (mg <= 0 || mg > inputMg) {
      throw StateError(
          'Received metal must be positive and cannot exceed the sent net weight.');
    }
    if (purity <= 0 || purity > 100000 || fineMg(mg, purity) <= 0) {
      throw StateError(
          'Enter purity above 0 and up to 100% with a measurable fine weight.');
    }
  }
}

abstract interface class MeltingWorkflow {
  Future<List<MeltingBatch>> meltingBatches({String? metal});
  Future<void> recordReceipt(String batchNo,
      {MeltingBatch? correction,
      required int receivedMg,
      required int purityMilliPercent,
      required String note});
  Future<void> verifyAndPost(MeltingBatch reviewed, {required String note});
}
