import 'package:sqflite/sqflite.dart';

import 'package:lotus_erp/core/logging/app_logger.dart';

/// Defines the isolated Shop Profile database schema and upgrades.
///
/// Keeping this outside the repository helper allows the production migration
/// path to be tested without opening or altering an operator's local database.
class ShopDatabaseSchema {
  ShopDatabaseSchema._();

  static const int currentVersion = 18;

  static Future<void> configure(Database db) async {
    await db.rawQuery('PRAGMA busy_timeout = 3000');
    await db.rawQuery('PRAGMA journal_mode = WAL');
    await db.execute('PRAGMA foreign_keys = ON');
  }

  static Future<void> create(Database db, int version) async {
    AppLogger.debug('[SHOP PROFILE DB] Creating schema v$currentVersion.');

    await db.execute('''
      CREATE TABLE shop_profile (
        tenant_id TEXT PRIMARY KEY,
        legal_name TEXT, display_name TEXT, tagline TEXT,
        owner_name TEXT, owner_phone TEXT,
        brand_display_name TEXT, business_email TEXT,
        shop_phone TEXT, shop_whatsapp TEXT, help_desk_number TEXT,
        logo_path TEXT, logo_shape TEXT DEFAULT 'circle',
        signature_path TEXT, signature_shape TEXT DEFAULT 'square'
      )
    ''');

    await db.execute('''
      CREATE TABLE shop_address (
        tenant_id TEXT PRIMARY KEY,
        type TEXT, addr1 TEXT, addr2 TEXT, city TEXT,
        state TEXT, pincode TEXT, country TEXT,
        FOREIGN KEY (tenant_id) REFERENCES shop_profile (tenant_id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE shop_tax_gst (
        tenant_id TEXT PRIMARY KEY,
        gstin TEXT, legal_name TEXT, reg_date TEXT, taxpayer_type TEXT,
        bis_license_no TEXT, gold_bis_license_no TEXT, silver_bis_license_no TEXT,
        hallmarking_scope TEXT DEFAULT 'Gold & Silver',
        bis_registration_mode TEXT DEFAULT 'Single Registration',
        bis_valid_from TEXT, bis_valid_upto TEXT,
        gst_cert_path TEXT, bis_license_path TEXT,
        FOREIGN KEY (tenant_id) REFERENCES shop_profile (tenant_id) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE shop_branding (
        tenant_id TEXT PRIMARY KEY,
        website TEXT, instagram TEXT, facebook TEXT, youtube TEXT,
        whatsapp_channel TEXT,
        FOREIGN KEY (tenant_id) REFERENCES shop_profile (tenant_id) ON DELETE CASCADE
      )
    ''');

    await _createShopBankAccounts(db);
    await _createBankAccountIndexes(db);
    await _createFinanceAccountLinks(db);
    await _createLocalOwnerAccount(db);
  }

  static Future<void> _createShopBankAccounts(Database db) => db.execute('''
      CREATE TABLE shop_bank_accounts (
        id TEXT PRIMARY KEY,
        tenant_id TEXT NOT NULL,
        title TEXT, holder TEXT, bank TEXT, type TEXT,
        acc TEXT, ifsc TEXT, branch TEXT, upi TEXT, qr_image_path TEXT,
        is_active INTEGER DEFAULT 1,
        FOREIGN KEY (tenant_id) REFERENCES shop_profile (tenant_id) ON DELETE CASCADE
      )
    ''');

  static Future<void> upgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    AppLogger.debug(
      '[SHOP PROFILE DB] Upgrading from v$oldVersion to v$newVersion.',
    );

    if (oldVersion < 3) {
      await _addColumnIfMissing(
        db,
        'shop_profile',
        'logo_shape',
        "TEXT DEFAULT 'circle'",
      );
      await _addColumnIfMissing(
        db,
        'shop_profile',
        'signature_shape',
        "TEXT DEFAULT 'square'",
      );
    }
    if (oldVersion < 4) {
      await _addColumnIfMissing(
        db,
        'shop_tax_gst',
        'gold_bis_license_no',
        'TEXT',
      );
      await _addColumnIfMissing(
        db,
        'shop_tax_gst',
        'silver_bis_license_no',
        'TEXT',
      );
    }
    if (oldVersion < 5) {
      await _addColumnIfMissing(
        db,
        'shop_tax_gst',
        'hallmarking_scope',
        "TEXT DEFAULT 'Gold & Silver'",
      );
    }
    if (oldVersion < 6) {
      await _addColumnIfMissing(
        db,
        'shop_tax_gst',
        'bis_registration_mode',
        "TEXT DEFAULT 'Single Registration'",
      );
    }
    if (oldVersion < 7) {
      if (!await _tableExists(db, 'shop_branding')) {
        await db.execute('''
          CREATE TABLE shop_branding (
            tenant_id TEXT PRIMARY KEY,
            website TEXT, instagram TEXT, facebook TEXT, youtube TEXT,
            whatsapp_channel TEXT,
            FOREIGN KEY (tenant_id) REFERENCES shop_profile (tenant_id) ON DELETE CASCADE
          )
        ''');
      } else {
        await _addColumnIfMissing(db, 'shop_branding', 'instagram', 'TEXT');
        await _addColumnIfMissing(db, 'shop_branding', 'facebook', 'TEXT');
        await _addColumnIfMissing(db, 'shop_branding', 'youtube', 'TEXT');
        await _addColumnIfMissing(
          db,
          'shop_branding',
          'whatsapp_channel',
          'TEXT',
        );
      }
    }
    if (oldVersion < 8) {
      await _addColumnIfMissing(
        db,
        'shop_profile',
        'help_desk_number',
        'TEXT',
      );
    }
    if (!await _tableExists(db, 'local_owner_account')) {
      await _createLocalOwnerAccount(db);
    }
    if (oldVersion < 10) {
      await _addColumnIfMissing(
        db,
        'local_owner_account',
        'last_password_changed_at',
        'TEXT',
      );
    }
    if (oldVersion < 11) {
      if (!await _tableExists(db, 'shop_bank_accounts')) {
        await _createShopBankAccounts(db);
      }
      await _createBankAccountIndexes(db);
      await _createFinanceAccountLinks(db);
    }
    if (oldVersion < 18) {
      await _migrateOwnerProfile(db);
    }
  }

  // sqflite runs onUpgrade in a transaction. Copy only identity/profile data.
  static Future<void> _migrateOwnerProfile(Database db) async {
    final columns =
        (await db.rawQuery('PRAGMA table_info(local_owner_account)'))
            .map((row) => row['name'])
            .toSet();
    if (columns.contains('firebase_uid')) return;
    for (final column in [
      'recovery_email',
      'recovery_email_uid',
      'recovery_google_subject',
      'registration_company_name'
    ]) {
      await _addColumnIfMissing(db, 'local_owner_account', column, 'TEXT');
    }
    final unlinked = await db.rawQuery("""
      SELECT id FROM local_owner_account
      WHERE COALESCE(TRIM(recovery_email), '') = ''
         OR (COALESCE(TRIM(recovery_email_uid), '') = ''
             AND COALESCE(TRIM(recovery_google_subject), '') = '')
    """);
    if (unlinked.isNotEmpty) {
      throw const FormatException(
          'This shop needs a verified Firebase email before upgrading. '
          'The original database has been kept. Contact Lotus ERP support.');
    }
    await db.rawQuery('PRAGMA secure_delete = ON');
    await db.execute(
        'ALTER TABLE local_owner_account RENAME TO owner_before_firebase');
    await _createLocalOwnerAccount(db);
    await db.execute("""
      INSERT INTO local_owner_account
        (id, uid, username, name, mobile, email, firebase_uid,
         recovery_google_subject, registration_company_name, created_at,
         updated_at, last_password_changed_at)
      SELECT id, uid, username, name, mobile, LOWER(TRIM(recovery_email)),
         NULLIF(TRIM(recovery_email_uid), ''), recovery_google_subject,
         registration_company_name, created_at, updated_at, last_password_changed_at
      FROM owner_before_firebase
    """);
    await db.execute('DROP TABLE owner_before_firebase');
  }

  static Future<void> _createBankAccountIndexes(Database db) async {
    await db.execute('''
      CREATE INDEX IF NOT EXISTS idx_shop_bank_accounts_tenant_active
      ON shop_bank_accounts (tenant_id, is_active)
    ''');
  }

  /// Records only the finance accounts created or adopted by Shop Profile.
  /// This prevents profile edits from mutating manually-created Bank Book rows.
  static Future<void> _createFinanceAccountLinks(Database db) => db.execute('''
    CREATE TABLE IF NOT EXISTS shop_profile_finance_account_links (
      tenant_id TEXT NOT NULL,
      shop_bank_account_id TEXT NOT NULL,
      finance_bank_account_id INTEGER NOT NULL,
      PRIMARY KEY (tenant_id, shop_bank_account_id),
      UNIQUE (finance_bank_account_id),
      FOREIGN KEY (shop_bank_account_id)
        REFERENCES shop_bank_accounts (id) ON DELETE CASCADE
    )
  ''');

  static Future<void> _createLocalOwnerAccount(Database db) => db.execute('''
    CREATE TABLE IF NOT EXISTS local_owner_account (
      id INTEGER PRIMARY KEY CHECK (id = 1),
      uid TEXT NOT NULL UNIQUE,
      username TEXT NOT NULL UNIQUE COLLATE NOCASE,
      name TEXT NOT NULL,
      mobile TEXT NOT NULL,
      email TEXT NOT NULL COLLATE NOCASE,
      firebase_uid TEXT,
      recovery_google_subject TEXT,
      registration_company_name TEXT,
      created_at TEXT NOT NULL,
      updated_at TEXT NOT NULL,
      last_password_changed_at TEXT
    )
  ''');

  static Future<bool> _tableExists(Database db, String tableName) async {
    final rows = await db.rawQuery(
      '''
      SELECT 1 FROM sqlite_master
      WHERE type = 'table' AND name = ?
      LIMIT 1
      ''',
      [tableName],
    );
    return rows.isNotEmpty;
  }

  static Future<void> _addColumnIfMissing(
    Database db,
    String table,
    String column,
    String declaration,
  ) async {
    final columns = await db.rawQuery('PRAGMA table_info($table)');
    final exists = columns.any((row) => row['name'] == column);
    if (!exists) {
      await db.execute('ALTER TABLE $table ADD COLUMN $column $declaration');
    }
  }
}
