import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/domain/rupee_precision.dart';
import 'package:lotus_erp/features/finance/transactions/domain/services/receipt_allocation.dart';

void main() {
  test('ties use line order and never exceed a line balance', () {
    expect(allocateReceipt(3, [100, 100, 100, 100, 100]), [1, 1, 1, 0, 0]);
    expect(allocateReceipt(0, [0, 0]), [0, 0]);
    expect(() => allocateReceipt(4, [1, 2]), throwsStateError);
    expect(() => allocateReceipt(1, [-1, 2]), throwsStateError);
    expect(RupeePrecision.paise(1.005), 101);
    expect(RupeePrecision.paise(-1.005), -101);
  });

  test('1000 baskets reconcile by payment mode and by line', () {
    final random = Random(1019);
    for (var sample = 0; sample < 1000; sample++) {
      final remaining =
          List.generate(1 + random.nextInt(40), (_) => random.nextInt(100000));
      var due = remaining.fold<int>(0, (a, b) => a + b);
      for (var mode = 0; mode < 4; mode++) {
        final amount = mode == 3 ? due : random.nextInt(due + 1);
        final result = allocateReceipt(amount, remaining);
        expect(result.fold<int>(0, (a, b) => a + b), amount);
        for (var i = 0; i < result.length; i++) {
          if (result[i] < 0 || result[i] > remaining[i]) {
            fail('Invalid allocation for basket $sample, line $i');
          }
          remaining[i] -= result[i];
        }
        due -= amount;
      }
      expect(remaining, everyElement(0));
    }
  });
}
