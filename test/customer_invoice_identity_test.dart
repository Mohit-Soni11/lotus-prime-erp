import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/models/customer/customer_enums/customer_list_enums.dart';
import 'package:lotus_erp/models/customer/customer_list/customer_list_ui_model.dart';

void main() {
  CustomerListItemModel customer({
    String pan = '',
    String proofType = '',
    String proofNumber = '',
  }) =>
      CustomerListItemModel(
        id: 1,
        name: 'Customer',
        mobile: '9876543210',
        city: 'Patna',
        type: CustomerType.standard,
        billCount: 0,
        createdAt: DateTime(2026),
        initials: 'CU',
        panNumber: pan,
        idProofType: proofType,
        idProofNumber: proofNumber,
      );

  test('uses separate PAN and Aadhaar proof from customer profile', () {
    final profile = customer(
      pan: 'abcde1234f',
      proofType: 'Aadhar Card',
      proofNumber: '1234 5678 9012',
    );
    expect(profile.panCardNumber, 'ABCDE1234F');
    expect(profile.aadhaarNumber, '1234 5678 9012');
  });

  test('uses PAN ID proof only when separate PAN is absent', () {
    final profile = customer(
      proofType: 'PAN Card',
      proofNumber: 'abcde1234f',
    );
    expect(profile.panCardNumber, 'ABCDE1234F');
    expect(profile.aadhaarNumber, isEmpty);
  });

  test('does not treat another ID proof as Aadhaar', () {
    final profile = customer(
      proofType: 'Driving License',
      proofNumber: 'DL12345',
    );
    expect(profile.aadhaarNumber, isEmpty);
    expect(profile.panCardNumber, isEmpty);
  });
}
