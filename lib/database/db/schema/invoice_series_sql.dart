// Keep the expressions identical in CREATE INDEX and SELECT. The formatter
// accepts historical 2–6 character shop codes and normalizes to two letters.
abstract final class InvoiceSeriesSql {
  static const _number = "upper(trim(bill_no, char(9,10,11,12,13,32)))";
  static const _dash = "instr($_number, '-')";
  static const _prefix =
      'substr($_number, 1, 2) || substr($_number, $_dash, 7)';
  static const _digits = 'substr($_number, $_dash + 7)';
  static const _sequence = 'CAST($_digits AS INTEGER)';
  static const _gst = "(upper(trim(bill_type)) = 'GST')";

  static const createIndex = '''
    CREATE INDEX IF NOT EXISTS idx_bills_series_sequence
    ON bills(($_prefix), $_gst, $_sequence DESC)
  ''';

  // Exclude malformed and legacy numbers before taking the highest sequence.
  // Leading zeroes are padding, so lexical ordering would fail after 999.
  static const latest = '''
    SELECT $_sequence AS sequence FROM bills
    WHERE ($_prefix) = ? AND $_gst = ?
      AND $_dash BETWEEN 3 AND 7
      AND substr($_number, 1, $_dash - 1) NOT GLOB '*[^A-Z0-9]*'
      AND $_digits <> '' AND $_digits NOT GLOB '*[^0-9]*'
      AND CAST($_sequence AS TEXT) = ltrim($_digits, '0')
    ORDER BY $_sequence DESC LIMIT 1
  ''';
}
