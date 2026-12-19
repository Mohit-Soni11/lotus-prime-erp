/// Assign a payment mode to outstanding lines, in paise, without overdrawing
/// a line. Break equal remainders in document order for repeatable receipts.
List<int> allocateReceipt(int amount, List<int> capacity) {
  final total = capacity.fold<int>(0, (a, b) => a + b);
  if (amount < 0 || capacity.any((n) => n < 0) || amount > total) {
    throw StateError('Invalid payment allocation.');
  }
  if (amount == 0) return List.filled(capacity.length, 0);
  final divisor = BigInt.from(total);
  final parts = <int>[];
  final remainders = <BigInt>[];
  var left = amount;
  for (final limit in capacity) {
    final weighted = BigInt.from(amount) * BigInt.from(limit);
    final share = (weighted ~/ divisor).toInt();
    parts.add(share);
    left -= share;
    remainders.add(weighted % divisor);
  }
  final ranked = List.generate(parts.length, (i) => i)
    ..sort((a, b) {
      final order = remainders[b].compareTo(remainders[a]);
      return order == 0 ? a.compareTo(b) : order;
    });
  for (var i = 0; i < left; i++) {
    parts[ranked[i]]++;
  }
  return parts;
}
