part of '../app_database.dart';

extension _Versions2To18 on AppDatabase {
  Future<void> _upgrade2To18(Migrator m, int from) async {
    if (from < 2) {
      await m.createTable(dailyRates);
    }
    if (from < 3) {
      await m.addColumn(customers, customers.entityType);
      await m.addColumn(customers, customers.firstName);
      await m.addColumn(customers, customers.lastName);
      await m.addColumn(customers, customers.companyName);
      await m.addColumn(customers, customers.contactPersonName);
      await m.addColumn(customers, customers.dateOfBirth);
      await m.addColumn(customers, customers.gender);
      await m.addColumn(customers, customers.anniversaryDate);
      await m.addColumn(customers, customers.whatsapp);
      await m.addColumn(customers, customers.email);
      await m.addColumn(customers, customers.alternateContact);
      await m.addColumn(customers, customers.panNumber);
      await m.addColumn(customers, customers.idProofType);
      await m.addColumn(customers, customers.idProofNumber);
      await m.addColumn(customers, customers.idProofDocPath);
      await m.addColumn(customers, customers.gstNumber);
      await m.addColumn(customers, customers.addressLine1);
      await m.addColumn(customers, customers.addressLine2);
      await m.addColumn(customers, customers.country);
      await m.addColumn(customers, customers.state);
      await m.addColumn(customers, customers.pincode);
      await m.addColumn(customers, customers.customerTier);
      await m.addColumn(customers, customers.membershipId);
    }
    if (from < 4) {
      await m.addColumn(stockItems, stockItems.description);
      await m.addColumn(stockItems, stockItems.category);
      await m.addColumn(stockItems, stockItems.purity);
      await m.addColumn(stockItems, stockItems.grossWeight);
      await m.addColumn(stockItems, stockItems.netWeight);
      await m.addColumn(stockItems, stockItems.wastage);
      await m.addColumn(stockItems, stockItems.makingCharge);
      await m.addColumn(stockItems, stockItems.makingChargeType);
      await m.addColumn(stockItems, stockItems.quantity);
      await m.addColumn(stockItems, stockItems.imagePath);
      await m.addColumn(stockItems, stockItems.location);
      await m.addColumn(stockItems, stockItems.isActive);
    }
    if (from < 5) await m.createTable(cashTransactions);
    if (from < 6) await m.addColumn(bills, bills.paidAmount);
    if (from < 7) {
      await m.createTable(bankAccounts);
      await m.createTable(bankTransactions);
    }
    if (from < 9) {
      await m.createTable(girviLoans);
      await m.createTable(girviPayments);
    }
    if (from < 10) {
      await m.createTable(suppliers);
      try {
        await m.addColumn(stockItems, stockItems.stoneValue);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(stockItems, stockItems.purchaseRate);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(stockItems, stockItems.supplierId);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
    }
    if (from < 12) {
      await _ensurePurchaseVoucherSchema();
    }
    if (from < 14) {
      try {
        await customStatement('DROP TABLE IF EXISTS "billing_settings"');
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      await m.createTable(salesBillingSettings);
      await m.createTable(purchaseBillingSettings);
    }
    if (from < 15) {
      await m.createTable(girviBillingSettings);
    }

    // ✅ v16 — Tax & GST table
    if (from < 16) {
      await m.createTable(taxGstConfigs);
      AppLogger.info('v16 migration applied for TaxGstConfigs.');
    }

    if (from < 17) {
      await _ensurePurchaseVoucherSchema();
      final purchaseVoucherUpgradeSql = <String>[
        'ALTER TABLE "purchase_vouchers" ADD COLUMN "supplier_invoice_no" TEXT',
        'ALTER TABLE "purchase_vouchers" ADD COLUMN "upi_paid" REAL NOT NULL DEFAULT 0.0',
        'ALTER TABLE "purchase_vouchers" ADD COLUMN "rate_per_kg" REAL NOT NULL DEFAULT 0.0',
        'ALTER TABLE "purchase_vouchers" ADD COLUMN "metal_paid_gross_weight" REAL NOT NULL DEFAULT 0.0',
        'ALTER TABLE "purchase_vouchers" ADD COLUMN "metal_paid_purity" REAL NOT NULL DEFAULT 0.0',
        'ALTER TABLE "purchase_vouchers" ADD COLUMN "metal_paid_fine" REAL NOT NULL DEFAULT 0.0',
        'ALTER TABLE "purchase_vouchers" ADD COLUMN "metal_paid_value" REAL NOT NULL DEFAULT 0.0',
        'ALTER TABLE "purchase_vouchers" ADD COLUMN "due_mode" TEXT',
        'ALTER TABLE "purchase_vouchers" ADD COLUMN "excess_mode" TEXT',
        'ALTER TABLE "purchase_vouchers" ADD COLUMN "promise_date" INTEGER',
        'ALTER TABLE "purchase_vouchers" ADD COLUMN "payment_meta" TEXT',
        'ALTER TABLE "purchase_voucher_items" ADD COLUMN "quantity" INTEGER NOT NULL DEFAULT 1',
      ];

      for (final statement in purchaseVoucherUpgradeSql) {
        try {
          await customStatement(statement);
        } catch (e, s) {
          _handleMigrationError(e, s);
        }
      }

      AppLogger.info('v17 purchase voucher migration applied.');
    }

    if (from < 18) {
      try {
        await m.addColumn(bills, bills.billingMode);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(bills, bills.billType);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(bills, bills.paymentStatus);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(bills, bills.taxableAmount);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(bills, bills.cgstAmount);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(bills, bills.sgstAmount);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(bills, bills.gstAmount);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(bills, bills.makingTotal);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(bills, bills.cashPaid);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(bills, bills.upiPaid);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(bills, bills.cardPaid);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(bills, bills.advancePaid);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(bills, bills.dueAmount);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(bills, bills.tradeInDeduction);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(bills, bills.tradeInMode);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(bills, bills.promiseDate);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }

      try {
        await m.addColumn(billItems, billItems.lineNo);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(billItems, billItems.metalType);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(billItems, billItems.quantity);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(billItems, billItems.lessWeight);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(billItems, billItems.lessWeightPerPiece);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(billItems, billItems.fineWeight);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(billItems, billItems.makingChargeType);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(billItems, billItems.makingChargeInput);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(billItems, billItems.linkedStockItemId);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }
      try {
        await m.addColumn(billItems, billItems.linkedStockSku);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }

      try {
        await m.createTable(billTradeInItems);
      } catch (e, s) {
        _handleMigrationError(e, s);
      }

      AppLogger.info('v18 sales audit migration applied.');
    }
  }
}
