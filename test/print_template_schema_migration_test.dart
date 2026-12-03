import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/db/app_database.dart';
import 'package:lotus_erp/repositories/setting/billing_setup/booking_advance_billing_repo.dart';

void main() {
  test('v80 booking settings migrate without losing saved values', () async {
    final directory =
        await Directory.systemTemp.createTemp('lotus_booking_v80_');
    final databaseFile = File.fromUri(directory.uri.resolve('booking.sqlite'));
    try {
      final oldDatabase = AppDatabase.forTesting(NativeDatabase(databaseFile));
      final oldRepository = BookingAdvanceBillingRepo(db: oldDatabase);
      final original = (await oldRepository.fetch()).copyWith(
        documentPrefix: 'ADV',
        defaultDeliveryDays: 21,
      );
      expect(await oldRepository.save(original), isTrue);
      await oldDatabase.customStatement(
        'ALTER TABLE "booking_advance_billing_settings" '
        'ADD COLUMN "selected_template" TEXT NOT NULL DEFAULT "default"',
      );
      await oldDatabase.customStatement('PRAGMA user_version = 80');
      await oldDatabase.close();

      final upgraded = AppDatabase.forTesting(NativeDatabase(databaseFile));
      try {
        final restored = await BookingAdvanceBillingRepo(db: upgraded).fetch();
        expect(restored.documentPrefix, 'ADV');
        expect(restored.defaultDeliveryDays, 21);
        final columns = await upgraded
            .customSelect(
              'PRAGMA table_info("booking_advance_billing_settings")',
            )
            .get();
        expect(
          columns.map((column) => column.read<String>('name')),
          isNot(contains('selected_template')),
        );
      } finally {
        await upgraded.close();
      }
    } finally {
      await directory.delete(recursive: true);
    }
  });
}
