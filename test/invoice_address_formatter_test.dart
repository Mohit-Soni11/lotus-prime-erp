import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/core/formatting/invoice_address_formatter.dart';
import 'package:lotus_erp/features/settings/billing_setup/shop_info/domain/shop_print_information.dart';

void main() {
  test('invoice address shows only available customer fields', () {
    expect(
      InvoiceAddressFormatter.fromParts(street: 'East Lakshmi Nagar'),
      'East Lakshmi Nagar',
    );
    expect(
      InvoiceAddressFormatter.fromParts(
        street: 'East Lakshmi Nagar',
        city: 'Patna',
        state: 'Bihar',
        pincode: '800027',
      ),
      'East Lakshmi Nagar, Patna, Bihar, 800027',
    );
    expect(
      InvoiceAddressFormatter.fromParts(city: 'Patna', state: 'Bihar'),
      'Patna, Bihar',
    );
    expect(
      InvoiceAddressFormatter.fromParts(
        street: 'East Lakshmi Nagar',
        city: 'East Lakshmi Nagar, Patna, Bihar, 800027',
        state: 'Bihar',
        pincode: '800027',
      ),
      'East Lakshmi Nagar, Patna, Bihar, 800027',
    );
  });

  test('legacy address removes the trailing country without altering street',
      () {
    expect(
      InvoiceAddressFormatter.withoutCountry(
        'India Gate Road, Patna, Bihar, 800027, INDIA',
      ),
      'India Gate Road, Patna, Bihar, 800027',
    );
    expect(
      InvoiceAddressFormatter.withoutCountry('India Gate Road'),
      'India Gate Road',
    );
    expect(
      InvoiceAddressFormatter.withoutCountry(
        'India Gate Road, India, Patna, Bihar, 800027, India',
      ),
      'India Gate Road, Patna, Bihar, 800027',
    );
  });

  test('shop print profile builds business address without country', () {
    final fields = ShopPrintInformationCatalog.fromPayload({
      'address': {
        'addr1': 'Main Market, India',
        'city': 'Patna',
        'state': 'Bihar',
        'pincode': '800027',
        'country': 'India',
      },
    });
    final address =
        fields.firstWhere((field) => field.id == 'business_address');
    expect(address.value, 'Main Market, Patna, Bihar, 800027');

    const legacy = ShopPrintDocumentField(
      id: 'business_address',
      label: 'Business Address',
      value: 'Main Market, Patna, Bihar, 800027, India',
      group: ShopPrintFieldGroup.address,
    );
    expect(legacy.displayText, 'Main Market, Patna, Bihar, 800027');
    expect(
      InvoiceAddressFormatter.fromParts(
        street: 'Main Market, India',
        city: 'Patna',
        state: 'Bihar',
        pincode: '800027',
      ),
      'Main Market, Patna, Bihar, 800027',
    );
  });
}
