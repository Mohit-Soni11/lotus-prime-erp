part of '../purchase_entry_repository.dart';

extension _VoucherSequence on PurchaseEntryRepository {
  Future<int> _nextVoucherSequence({
    String? voucherPrefix,
    String documentCode = 'PUR',
    String? yearToken,
  }) async {
    try {
      if (voucherPrefix != null && yearToken != null) {
        final rows = await _db
            .customSelect(
              'SELECT voucher_no FROM purchase_vouchers',
            )
            .get();
        final normalizedPrefix =
            PosInvoiceSeriesFormatter.normalizeBusinessCode(voucherPrefix);
        final normalizedYear =
            PosInvoiceSeriesFormatter.normalizeFinancialYearToken(yearToken);
        final normalizedDocumentCode = documentCode.trim().toUpperCase();

        var maxSeriesSequence = 0;
        for (final row in rows) {
          final sequence = _purchaseDocumentSequence(
            row.read<String>('voucher_no'),
            voucherPrefix: normalizedPrefix,
            documentCode: normalizedDocumentCode,
            yearToken: normalizedYear,
          );
          if (sequence > maxSeriesSequence) {
            maxSeriesSequence = sequence;
          }
        }

        return maxSeriesSequence + 1;
      }

      final row = await _db
          .customSelect(
            'SELECT COALESCE(MAX(sequence_no), 0) AS max_no FROM purchase_vouchers',
          )
          .getSingle();
      final currentMax = row.read<int>('max_no');
      return currentMax + 1;
    } catch (error) {
      AppLogger.debug('PurchaseEntryRepository.getNextSequence: $error');
      return 1;
    }
  }

  String _formatSaveError(Object error) {
    if (error is PurchasePostingException) {
      return error.message;
    }

    final detail = error.toString();
    final lower = detail.toLowerCase();
    if (lower.contains('unique constraint') ||
        lower.contains('constraint failed')) {
      return 'This purchase could not be saved because a duplicate voucher, unit code or HUID already exists.';
    }
    return detail;
  }

  int _purchaseDocumentSequence(
    String voucherNo, {
    required String voucherPrefix,
    required String documentCode,
    required String yearToken,
  }) {
    final normalized = voucherNo.trim().toUpperCase();
    final current = RegExp(
      '^${RegExp.escape(voucherPrefix)}-${RegExp.escape(documentCode)}-'
      '${RegExp.escape(yearToken)}-(\\d+)\$',
    ).firstMatch(normalized);
    if (current != null) {
      return int.tryParse(current.group(1) ?? '') ?? 0;
    }

    final legacy = RegExp(
      '^${RegExp.escape(voucherPrefix)}-${RegExp.escape(documentCode)}-'
      '(\\d{4})-(\\d+)\$',
    ).firstMatch(normalized);
    if (legacy != null &&
        PosInvoiceSeriesFormatter.normalizeFinancialYearToken(
              legacy.group(1) ?? '',
            ) ==
            yearToken) {
      return int.tryParse(legacy.group(2) ?? '') ?? 0;
    }

    return 0;
  }
}
