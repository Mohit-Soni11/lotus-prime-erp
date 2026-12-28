part of '../girvi_repository.dart';

extension GirviRepositoryDelivery on GirviRepository {
  Future<bool> markGirviDelivered({
    required int loanId,
    required DateTime deliveredAt,
    String? deliveredBy,
  }) async {
    return _db.transaction(() async {
      final loan = await getLoanById(loanId);
      if (loan == null) throw StateError('Girvi loan not found');
      if (GirviStatus.fromDb(loan.status) != GirviStatus.readyForDelivery) {
        throw StateError('Girvi must be fully settled before delivery');
      }
      // A ticket may have been marked ready by an earlier app version.
      // Re-read the ledger in this transaction at the original settlement date.
      final account = (await getLoansWithCustomer(loanId: loanId)).single;
      if (!_fullySettled(account.principalDue, account.netInterestDue) &&
          !await _hasCompleteLegacySettlement(loan, account)) {
        throw StateError(
            'Outstanding balance. Review the Girvi settlement before delivery.');
      }
      final settled = loan.releaseDate;
      if (settled != null &&
          deliveredAt
              .isBefore(DateTime(settled.year, settled.month, settled.day))) {
        throw ArgumentError('Delivery cannot precede settlement.');
      }
      return updateLoan(
        loanId,
        GirviLoansCompanion(
          status: drift.Value(GirviStatus.released.dbValue),
          deliveredAt: drift.Value(deliveredAt),
          releasedBy: drift.Value(deliveredBy ?? loan.releasedBy),
          updatedAt: drift.Value(DateTime.now()),
        ),
      );
    });
  }

  // Older tickets can carry a complete settlement on the loan itself.
  // Never let a summary override a posted payment or a missing amount.
  Future<bool> _hasCompleteLegacySettlement(
      GirviLoan loan, GirviLoanWithCustomer account) async {
    final principal = loan.releasePrincipal;
    final paid = loan.releaseTotalAmount;
    final interest = loan.releaseInterest ?? 0;
    if (loan.releaseDate == null ||
        principal == null ||
        paid == null ||
        principal <= 0 ||
        interest < 0 ||
        (loan.releaseDiscount ?? 0) != 0 ||
        (loan.releasePenalty ?? 0) != 0 ||
        !RupeePrecision.sameAmount(principal, account.principalDue) ||
        !RupeePrecision.sameAmount(interest, account.netInterestDue) ||
        !RupeePrecision.sameAmount(paid, principal + interest)) {
      return false;
    }
    final receipt = await (_db.select(_db.girviPayments)
          ..where((p) => p.girviId.equals(loan.id))
          ..limit(1))
        .getSingleOrNull();
    return receipt == null;
  }
}
