class StandardAmountWords {
  StandardAmountWords._();

  static const _ones = [
    '',
    'One',
    'Two',
    'Three',
    'Four',
    'Five',
    'Six',
    'Seven',
    'Eight',
    'Nine',
    'Ten',
    'Eleven',
    'Twelve',
    'Thirteen',
    'Fourteen',
    'Fifteen',
    'Sixteen',
    'Seventeen',
    'Eighteen',
    'Nineteen',
  ];
  static const _tens = [
    '',
    '',
    'Twenty',
    'Thirty',
    'Forty',
    'Fifty',
    'Sixty',
    'Seventy',
    'Eighty',
    'Ninety',
  ];

  static String rupees(double amount) {
    if (!amount.isFinite || amount < 0) {
      throw ArgumentError.value(
          amount, 'amount', 'Must be finite and positive');
    }
    final paise = (amount * 100).round();
    final whole = paise ~/ 100;
    final fraction = paise % 100;
    final wholeWords = whole == 0 ? 'Zero' : _integer(whole);
    if (fraction == 0) return 'Rupees $wholeWords Only';
    return 'Rupees $wholeWords and ${_underHundred(fraction)} Paise Only';
  }

  static String _integer(int value) {
    if (value < 100) return _underHundred(value);
    if (value < 1000) {
      return '${_ones[value ~/ 100]} Hundred${_remainder(value % 100)}';
    }
    for (final group in const [
      (10000000, 'Crore'),
      (100000, 'Lakh'),
      (1000, 'Thousand'),
    ]) {
      if (value >= group.$1) {
        return '${_integer(value ~/ group.$1)} ${group.$2}'
            '${_remainder(value % group.$1)}';
      }
    }
    throw StateError('Unreachable amount');
  }

  static String _remainder(int value) =>
      value == 0 ? '' : ' ${_integer(value)}';

  static String _underHundred(int value) {
    if (value < 20) return _ones[value];
    final tens = _tens[value ~/ 10];
    final ones = _ones[value % 10];
    return ones.isEmpty ? tens : '$tens $ones';
  }
}
