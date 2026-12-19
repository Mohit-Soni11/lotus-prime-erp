import 'dart:collection';
import 'package:lotus_erp/core/domain/money.dart';

class DayBookMoneyEntry {
  const DayBookMoneyEntry({
    required this.date,
    required this.amount,
    required this.incoming,
    required this.isCash,
    required this.category,
    required this.paymentMode,
    required this.transactionId,
    this.accountName,
    this.partyName,
    this.referenceId,
    this.referenceType,
    this.isInternalTransfer = false,
    this.chequeNumber,
    this.chequeStatus,
    this.valueDate,
    this.reportDayEnd,
    this.isReconciled = false,
  });

  final DateTime date;
  final double amount;
  final bool incoming;
  final bool isCash;
  final String category;
  final String paymentMode;
  final String transactionId;
  final String? accountName;
  final String? partyName;
  final String? referenceId;
  final String? referenceType;
  final bool isInternalTransfer;
  final String? chequeNumber;
  final String? chequeStatus;
  final DateTime? valueDate;
  final DateTime? reportDayEnd;
  final bool isReconciled;

  bool get isUnclearedCheque {
    if (isCash || paymentMode.toUpperCase() != 'CHEQUE') return false;
    final status = chequeStatus?.toUpperCase();
    if (status == 'BOUNCED') return false;
    if (status != 'CLEARED') return true;
    return valueDate != null &&
        reportDayEnd != null &&
        !valueDate!.isBefore(reportDayEnd!);
  }
}

/// Posted movements only. Non-cash shadow rows in cash_transactions are ignored.
class DayBookMoneyFlow {
  DayBookMoneyFlow({
    required this.openingCash,
    required this.openingBank,
    required List<DayBookMoneyEntry> entries,
    this.bankAccountCount,
    Map<DateTime, double> bankOpeningAdditionsByDay = const {},
  })  : bankOpeningAdditionsByDay = Map.unmodifiable(bankOpeningAdditionsByDay),
        entries = List.unmodifiable(entries);

  final double openingCash;
  final double openingBank;
  final int? bankAccountCount;

  /// Opening balances of accounts activated after the period's first day.
  final Map<DateTime, double> bankOpeningAdditionsByDay;
  double get bankOpeningAdditions =>
      Money.sum(bankOpeningAdditionsByDay.values);
  final List<DayBookMoneyEntry> entries;

  double _sum(bool Function(DayBookMoneyEntry) include) =>
      Money.sum(entries.where(include).map((entry) => entry.amount));

  double get cashIn => _sum((entry) => entry.isCash && entry.incoming);
  double get cashOut => _sum((entry) => entry.isCash && !entry.incoming);
  double get bankIn => _sum((entry) => !entry.isCash && entry.incoming);
  double get bankOut => _sum((entry) => !entry.isCash && !entry.incoming);
  double get closingCash => Money.sum([openingCash, cashIn, -cashOut]);
  double get closingBank =>
      Money.sum([openingBank, bankOpeningAdditions, bankIn, -bankOut]);
  double get openingTotal => Money.sum([openingCash, openingBank]);
  double get closingTotal => Money.sum([closingCash, closingBank]);

  double get moneyIn =>
      _sum((entry) => entry.incoming && !entry.isInternalTransfer);
  double get moneyOut =>
      _sum((entry) => !entry.incoming && !entry.isInternalTransfer);
  double get internalIn =>
      _sum((entry) => entry.incoming && entry.isInternalTransfer);
  double get internalOut =>
      _sum((entry) => !entry.incoming && entry.isInternalTransfer);
  double get unclearedChequeIn =>
      _sum((entry) => entry.incoming && entry.isUnclearedCheque);
  double get unclearedChequeOut =>
      _sum((entry) => !entry.incoming && entry.isUnclearedCheque);

  Map<String, double> bySource({required bool incoming}) =>
      _group(incoming: incoming, keyOf: (entry) => _sourceKey(entry.category));

  Map<String, double> byMode({required bool incoming}) =>
      _group(incoming: incoming, keyOf: (entry) => entry.paymentMode);

  Map<String, double> byBankAccount({required bool incoming}) => _group(
        incoming: incoming,
        keyOf: (entry) => entry.accountName ?? 'Unassigned Account',
        bankOnly: true,
      );

  Map<String, double> byBankReconciliation({required bool incoming}) => _group(
        incoming: incoming,
        keyOf: (entry) {
          if (entry.isUnclearedCheque) return 'Uncleared Cheque';
          if (entry.chequeStatus?.toUpperCase() == 'BOUNCED') {
            return 'Bounced Cheque';
          }
          return entry.isReconciled ? 'Statement Matched' : 'Unreconciled';
        },
        bankOnly: true,
      );

  Map<String, double> _group({
    required bool incoming,
    required String Function(DayBookMoneyEntry) keyOf,
    bool bankOnly = false,
  }) {
    final values = <String, double>{};
    for (final entry in entries) {
      if (entry.incoming != incoming ||
          entry.isInternalTransfer ||
          (bankOnly && entry.isCash)) {
        continue;
      }
      final key = keyOf(entry);
      values[key] = Money.sum([values[key] ?? 0, entry.amount]);
    }
    return UnmodifiableMapView(values);
  }

  static String _sourceKey(String category) => switch (category) {
        'SALE_PAYMENT' => 'SALE',
        'ADVANCE_RECEIVED' => 'ADVANCE',
        'MISC_CREDIT' => 'MISC_INCOME',
        'MISC_DEBIT' => 'MISC_EXPENSE',
        _ => category,
      };
}
