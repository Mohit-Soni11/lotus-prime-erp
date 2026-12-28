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

  test('customer details group the state and PIN on their own line', () {
    for (final tail in ['Bihar, 800027', 'Bihar 800027', 'Bihar - 800027']) {
      expect(
        InvoiceAddressFormatter.customerAddressLines(
            'Main Road, Patna, $tail, India'),
        'Main Road, Patna\nBihar 800027',
      );
    }
    expect(
        InvoiceAddressFormatter.customerAddressLines(
            'Noida, Uttar Pradesh, 201301'),
        'Noida\nUttar Pradesh 201301');
    expect(
        InvoiceAddressFormatter.customerAddressLines(
            'Srinagar, Jammu & Kashmir, 190001'),
        'Srinagar\nJammu & Kashmir 190001');
    expect(InvoiceAddressFormatter.customerAddressLines('Patna, BIHAR'),
        'Patna\nBIHAR');
  });

  test('inline state codes use the address line without repeating the state',
      () {
    for (final tail in [
      'Uttar Pradesh 201301',
      'UP, 201301',
      'Uttar Pradesh (09) 201301'
    ]) {
      expect(
          InvoiceAddressFormatter.customerAddressLines('Noida, $tail',
              stateCode: '09'),
          'Noida\nUttar Pradesh (09) 201301');
    }
    expect(
        InvoiceAddressFormatter.customerAddressLines('Road 09, Patna, 800001',
            stateCode: '10'),
        'Road 09, Patna\nBihar (10) 800001');
    expect(
        InvoiceAddressFormatter.customerAddressLines(
            'Main Road, New Delhi 110001',
            stateCode: '07'),
        'Main Road\nNew Delhi (07) 110001');
  });

  test('customer details preserve partial addresses without inventing a state',
      () {
    for (final text in [
      '',
      'Bihar 800027',
      'Main Road, Patna',
      'Bihar Road',
      'New Delhi 110001',
      'Patna, 800027'
    ]) {
      expect(InvoiceAddressFormatter.customerAddressLines(text), text);
    }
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
