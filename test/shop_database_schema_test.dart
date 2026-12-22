import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lotus_erp/database/local_database/shop_database_helper.dart';
import 'package:lotus_erp/database/local_database/shop_database_schema.dart';
import 'package:path/path.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqlite3/sqlite3.dart' as native;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  Future<Database> openShopDatabase(String path) {
    return openDatabase(
      path,
      version: ShopDatabaseSchema.currentVersion,
      onConfigure: ShopDatabaseSchema.configure,
      onCreate: ShopDatabaseSchema.create,
      onUpgrade: ShopDatabaseSchema.upgrade,
    );
  }

  test(
      'shop reads a consistent committed profile during a second connection write',
      () async {
    final directory = await Directory.systemTemp.createTemp('lotus_shop_read_');
    final path = join(directory.path, 'erp_master_db.db');
    final db = await openShopDatabase(path);
    final helper = ShopDatabaseHelper.forTesting(db);
    final writer = native.sqlite3.open(path);
    try {
      await db.insert(
          'shop_profile', {'tenant_id': 'test', 'display_name': 'Saved'});
      writer.execute('BEGIN EXCLUSIVE');
      writer.execute("UPDATE shop_profile SET display_name = 'Uncommitted'");
      final result = await helper
          .getMasterPayload('test')
          .timeout(const Duration(seconds: 4));
      expect(result!['basic_info']['display_name'], 'Saved');
      expect(result['banking_details'], isEmpty);
      writer.execute('ROLLBACK');
    } finally {
      writer.dispose();
      await db.close();
      await directory.delete(recursive: true);
    }
  });

  test('fresh Shop Profile database contains the current BIS schema', () async {
    final directory =
        await Directory.systemTemp.createTemp('lotus_shop_fresh_');
    final path = join(directory.path, 'erp_master_db.db');

    try {
      final database = await openShopDatabase(path);
      final columns =
          await database.rawQuery('PRAGMA table_info(shop_tax_gst)');
      final names = columns.map((column) => column['name']).toSet();

      expect(
          names,
          containsAll(<String>{
            'gold_bis_license_no',
            'silver_bis_license_no',
            'hallmarking_scope',
            'bis_registration_mode',
            'gst_cert_path',
            'bis_license_path',
          }));

      await database.close();
    } finally {
      await directory.delete(recursive: true);
    }
  });

  test('legacy Shop Profile database upgrades to the current BIS schema',
      () async {
    final directory =
        await Directory.systemTemp.createTemp('lotus_shop_upgrade_');
    final path = join(directory.path, 'erp_master_db.db');

    try {
      final legacy = await openDatabase(
        path,
        version: 3,
        onCreate: (database, _) async {
          await database.execute(
            'CREATE TABLE shop_profile (tenant_id TEXT PRIMARY KEY)',
          );
          await database.execute('''
            CREATE TABLE shop_tax_gst (
              tenant_id TEXT PRIMARY KEY,
              bis_license_no TEXT
            )
          ''');
        },
      );
      await legacy.close();

      final upgraded = await openShopDatabase(path);
      final columns =
          await upgraded.rawQuery('PRAGMA table_info(shop_tax_gst)');
      final names = columns.map((column) => column['name']).toSet();

      expect(
          names,
          containsAll(<String>{
            'gold_bis_license_no',
            'silver_bis_license_no',
            'hallmarking_scope',
            'bis_registration_mode',
          }));

      await upgraded.close();
    } finally {
      await directory.delete(recursive: true);
    }
  });

  test('v8 shop data survives the offline account migration', () async {
    final directory =
        await Directory.systemTemp.createTemp('lotus_shop_auth_upgrade_');
    final path = join(directory.path, 'erp_master_db.db');
    try {
      final oldDatabase = await openDatabase(
        path,
        version: 8,
        onCreate: (database, _) async {
          await database.execute(
              'CREATE TABLE shop_profile (tenant_id TEXT PRIMARY KEY, display_name TEXT)');
          await database.insert('shop_profile', {
            'tenant_id': 'SHOP-1',
            'display_name': 'Existing Shop',
          });
        },
      );
      await oldDatabase.close();

      final upgraded = await openShopDatabase(path);
      expect((await upgraded.query('shop_profile')).single['display_name'],
          'Existing Shop');
      expect(await upgraded.query('local_owner_account'), isEmpty);
      await upgraded.close();
    } finally {
      await directory.delete(recursive: true);
    }
  });

  test('v9 local accounts gain password-change audit metadata', () async {
    final directory =
        await Directory.systemTemp.createTemp('lotus_shop_password_upgrade_');
    final path = join(directory.path, 'erp_master_db.db');
    try {
      final legacy = await openDatabase(
        path,
        version: 9,
        onCreate: (database, _) async {
          await database.execute('''
            CREATE TABLE local_owner_account (
              id INTEGER PRIMARY KEY CHECK (id = 1),
              uid TEXT NOT NULL UNIQUE,
              username TEXT NOT NULL UNIQUE COLLATE NOCASE,
              name TEXT NOT NULL,
              mobile TEXT NOT NULL,
              password_salt BLOB NOT NULL,
              password_hash BLOB NOT NULL,
              recovery_salt BLOB NOT NULL,
              recovery_hash BLOB NOT NULL,
              failed_attempts INTEGER NOT NULL DEFAULT 0,
              locked_until TEXT,
              created_at TEXT NOT NULL,
              updated_at TEXT NOT NULL
            )
          ''');
        },
      );
      await legacy.close();

      final upgraded = await openShopDatabase(path);
      final columns =
          await upgraded.rawQuery('PRAGMA table_info(local_owner_account)');
      expect(columns.map((column) => column['name']),
          contains('last_password_changed_at'));
      final names = columns.map((column) => column['name']);
      expect(names, containsAll(['email', 'firebase_uid']));
      expect(names, isNot(contains('password_hash')));
      expect(names, isNot(contains('recovery_hash')));
      await upgraded.close();
    } finally {
      await directory.delete(recursive: true);
    }
  });

  test('Shop Profile data survives a database restart', () async {
    final directory =
        await Directory.systemTemp.createTemp('lotus_shop_restart_');
    final path = join(directory.path, 'erp_master_db.db');

    try {
      final initialDatabase = await openShopDatabase(path);
      final writer = ShopDatabaseHelper.forTesting(initialDatabase);

      final saved = await writer.upsertMasterPayload(<String, dynamic>{
        'tenant_id': 'SHOP-QA-001',
        'basic_info': <String, dynamic>{
          'legal_name': 'Lotus Jewellers Private Limited',
          'display_name': 'Lotus Jewellers',
          'tagline': 'Trusted jewellery',
          'owner_name': 'Quality Assurance',
          'owner_phone': '9876543210',
          'brand_display_name': 'Lotus Jewellers',
          'business_email': 'support@lotusjewellers.com',
          'shop_phone': '9876543210',
          'shop_whatsapp': '9876543210',
          'help_desk_number': '9123456780',
          'logo_path': 'C:/qa/logo.png',
          'logo_shape': 'circle',
          'signature_path': 'C:/qa/signature.png',
          'signature_shape': 'square',
        },
        'address': <String, dynamic>{
          'type': 'Head Office',
          'addr1': 'Main Road',
          'addr2': '',
          'city': 'Patna',
          'state': 'Bihar',
          'pincode': '800001',
          'country': 'India',
        },
        'tax_compliance': <String, dynamic>{
          'gstin': '10ABCDE1234F1Z5',
          'legal_name': 'Lotus Jewellers Private Limited',
          'reg_date': '01/07/2026',
          'taxpayer_type': 'Regular',
          'bis_license_no': 'Gold: HM/C-GOLD | Silver: HM/C-SILVER',
          'gold_bis_license_no': 'HM/C-GOLD',
          'silver_bis_license_no': 'HM/C-SILVER',
          'hallmarking_scope': 'Gold & Silver',
          'bis_registration_mode': 'Separate Registrations',
          'gst_cert_path': 'C:/qa/gst-certificate.pdf',
          'bis_license_path': 'C:/qa/bis-license.pdf',
        },
        'branding_social': <String, dynamic>{
          'website': 'lotusjewellers.com',
          'instagram': '@lotusjewellers',
          'facebook': 'facebook.com/lotusjewellers',
          'youtube': 'youtube.com/@lotusjewellers',
          'whatsapp_channel': 'whatsapp.com/channel/lotus',
        },
        'banking_details': <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'bank-qa-001',
            'title': 'Primary Current Account',
            'holder': 'Lotus Jewellers Private Limited',
            'bank': 'Quality Bank',
            'type': 'Current',
            'acc': '1234567890123456',
            'ifsc': 'QALB0000001',
            'branch': 'Patna',
            'upi': 'lotus@qbank',
            'qr_image_path': 'C:/qa/upi-qr.png',
          },
        ],
      });
      expect(saved, isTrue);
      await initialDatabase.close();

      final restartedDatabase = await openShopDatabase(path);
      final reader = ShopDatabaseHelper.forTesting(restartedDatabase);
      final restored = await reader.getMasterPayload('SHOP-QA-001');

      expect(restored, isNotNull);
      expect(restored!['basic_info']['legal_name'],
          'Lotus Jewellers Private Limited');
      expect(restored['basic_info']['help_desk_number'], '9123456780');
      expect(restored['address']['pincode'], '800001');
      expect(restored['tax_compliance']['gold_bis_license_no'], 'HM/C-GOLD');
      expect(
          restored['tax_compliance']['silver_bis_license_no'], 'HM/C-SILVER');
      expect(restored['tax_compliance']['bis_registration_mode'],
          'Separate Registrations');
      expect(restored['tax_compliance']['gst_cert_path'],
          'C:/qa/gst-certificate.pdf');
      expect(restored['branding_social']['instagram'], '@lotusjewellers');
      expect(
        restored['branding_social']['whatsapp_channel'],
        'whatsapp.com/channel/lotus',
      );
      expect(restored['banking_details'], hasLength(1));
      expect(restored['banking_details'].single['acc'], '1234567890123456');

      await restartedDatabase.close();
    } finally {
      await directory.delete(recursive: true);
    }
  });

  test('v10 Shop Profile database gains safe banking link infrastructure',
      () async {
    final directory =
        await Directory.systemTemp.createTemp('lotus_shop_links_upgrade_');
    final path = join(directory.path, 'erp_master_db.db');

    try {
      final legacy = await openDatabase(
        path,
        version: 10,
        onCreate: (database, _) async {
          await database.execute(
            'CREATE TABLE shop_profile (tenant_id TEXT PRIMARY KEY)',
          );
          await database.execute('''
            CREATE TABLE shop_bank_accounts (
              id TEXT PRIMARY KEY,
              tenant_id TEXT,
              is_active INTEGER DEFAULT 1
            )
          ''');
        },
      );
      await legacy.close();

      final upgraded = await openShopDatabase(path);
      final linkTable = await upgraded.rawQuery('''
        SELECT name FROM sqlite_master
        WHERE type = 'table' AND name = 'shop_profile_finance_account_links'
      ''');
      final indexes = await upgraded.rawQuery(
        'PRAGMA index_list(shop_bank_accounts)',
      );

      expect(linkTable, isNotEmpty);
      expect(
        indexes.map((index) => index['name']),
        contains('idx_shop_bank_accounts_tenant_active'),
      );
      await upgraded.close();
    } finally {
      await directory.delete(recursive: true);
    }
  });

  test('finance account links are isolated per tenant', () async {
    final directory =
        await Directory.systemTemp.createTemp('lotus_shop_links_scope_');
    final path = join(directory.path, 'erp_master_db.db');
    try {
      final database = await openShopDatabase(path);
      final helper = ShopDatabaseHelper.forTesting(database);
      await database.insert('shop_profile', {'tenant_id': 'SHOP-A'});
      await database.insert('shop_profile', {'tenant_id': 'SHOP-B'});
      await database.insert('shop_bank_accounts', {
        'id': 'bank-a',
        'tenant_id': 'SHOP-A',
        'is_active': 1,
      });
      await database.insert('shop_bank_accounts', {
        'id': 'bank-b',
        'tenant_id': 'SHOP-B',
        'is_active': 1,
      });

      await helper.replaceFinanceAccountLinks(
        tenantId: 'SHOP-A',
        links: const {'bank-a': 10},
      );
      await helper.replaceFinanceAccountLinks(
        tenantId: 'SHOP-B',
        links: const {'bank-b': 20},
      );

      expect(
          await helper.financeAccountLinksForTenant('SHOP-A'), {'bank-a': 10});
      expect(
          await helper.financeAccountLinksForTenant('SHOP-B'), {'bank-b': 20});
      await database.close();
    } finally {
      await directory.delete(recursive: true);
    }
  });
}
