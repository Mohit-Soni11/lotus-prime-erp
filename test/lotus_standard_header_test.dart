import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/features/print_templates/application/standard/lotus_standard_header_primitives.dart';

void main() {
  test('owner and alternate mobiles share one line without duplication', () {
    expect(
      LotusStandardHeaderPrimitives.phoneNumbers(
        '9876543210',
        '9123456780',
      ),
      '9876543210, 9123456780',
    );
    expect(
      LotusStandardHeaderPrimitives.phoneNumbers(
        '+91 9876543210',
        '9876543210',
      ),
      '9876543210',
    );
    expect(
      LotusStandardHeaderPrimitives.phoneNumbers('', '123'),
      isEmpty,
    );
  });
}
