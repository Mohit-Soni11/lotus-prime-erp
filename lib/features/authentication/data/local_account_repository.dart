import 'package:sqflite/sqflite.dart';

import '../../../database/local_database/shop_database_helper.dart';

class LocalAccountRepository {
  LocalAccountRepository({ShopDatabaseHelper? helper})
      : _helper = helper ?? ShopDatabaseHelper();

  final ShopDatabaseHelper _helper;

  Future<Map<String, Object?>?> read() => _read().timeout(
        const Duration(seconds: 10),
        onTimeout: () => throw StateError(
            'The company profile is busy. Wait for the current operation to finish and retry.'),
      );

  Future<Map<String, Object?>?> _read() async {
    final db = await _helper.database;
    final rows = await db.query('local_owner_account', where: 'id = 1');
    return rows.isEmpty ? null : rows.single;
  }

  Future<void> create(Map<String, Object?> values) async {
    final db = await _helper.database;
    await db.insert('local_owner_account', {'id': 1, ...values},
        conflictAlgorithm: ConflictAlgorithm.abort);
  }

  Future<void> update(String uid, Map<String, Object?> values) async {
    final db = await _helper.database;
    if (await db.update('local_owner_account', values,
            where: 'id = 1 AND uid = ?', whereArgs: [uid]) !=
        1) {
      throw StateError('Owner profile changed. Sign in again.');
    }
  }

  /// Pin a pre-Firebase profile only after Firebase verifies its linked email.
  Future<bool> bindUid(String uid, String email, String firebaseUid) async {
    final db = await _helper.database;
    return await db.update('local_owner_account', {'firebase_uid': firebaseUid},
            where: 'id = 1 AND uid = ? AND email = ? AND firebase_uid IS NULL '
                "AND COALESCE(TRIM(recovery_google_subject), '') != ''",
            whereArgs: [uid, email]) ==
        1;
  }
}
