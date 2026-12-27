import 'dart:io';
import '../../../company_sync/data/sync_binding.dart';
import 'package:sqlite3/sqlite3.dart';
import '../data/backup_locations.dart';
import '../data/backup_http_transport.dart';
import '../data/backup_restore_service.dart';
import '../data/backup_store.dart';
import '../data/google_drive_auth.dart';
import '../data/google_drive_backup_service.dart';
import '../data/backup_file_safety.dart';
import 'backup_application_lease.dart';
import 'backup_coordinator.dart';
import 'backup_key_store.dart';
import 'windows_backup_task.dart';

/// Runs one due backup or a pending Drive retry. No UI, migrations or restore.
class ScheduledBackupWorker {
  static Future<int> run() async {
    if (!WindowsBackupTask.supported) return 1;
    final lease = BackupApplicationLease();
    BackupCoordinator? coordinator;
    try {
      final paths = await BackupLocations.discover();
      if (!await WindowsBackupTask.enabled(paths)) return 0;
      await lease.acquire(paths);
      final prefs = SharedBusinessPreferences();
      final restore =
          BackupRestoreService(paths, prefs, clearSession: () async {});
      if (await restore.pending.exists() ||
          await restore.journal.exists() ||
          await restore.cleanupPending.exists()) {
        return 0;
      }
      final store = BackupStore(paths);
      final settings = await store.settings();
      final now = DateTime.now();
      if (!settings.schedule.isDue(now) &&
          !(settings.googleDriveEnabled &&
              (await store.records())
                  .any((r) => r.driveId == null && r.cloudError != null))) {
        return 0;
      }
      final transport = IoBackupHttpTransport();
      final auth = GoogleDriveAuth(http: transport);
      final shop = paths.resources.singleWhere((r) => r.id == 'shop');
      await requireNoLinks(shop.path);
      final owner = readOwner(shop.path);
      if (owner == null) return 1;
      final binding = await const WindowsBindingStore().read();
      if (binding != null &&
          (binding.uid != owner.id || binding.access != BillingAccess.active)) {
        // A transferred PC must not publish its stale copy on a timer.
        return 0;
      }
      final key = await BackupKeyStore().existing();
      if (key == null) return 1;
      Future<void> verifyOwner() async {
        if (!await WindowsBackupTask.enabled(paths) ||
            readOwner(shop.path) != owner) {
          throw StateError('Scheduled backup identity changed.');
        }
      }

      coordinator = BackupCoordinator(
          locations: paths,
          store: store,
          preferences: prefs,
          restore: restore,
          keyProvider: () async => key,
          drive: GoogleDriveBackupService(auth: auth, http: transport),
          requireLocalOwner: verifyOwner,
          requireOwner: () async {
            await verifyOwner();
            if (owner.subject == null ||
                owner.subject!.isEmpty ||
                auth.subject != owner.subject ||
                auth.email?.toLowerCase() != owner.email.toLowerCase()) {
              throw StateError(
                  'Reconnect the original company Google account.');
            }
          });
      await coordinator.initialize();
      await coordinator.scheduledTick(now);
      return coordinator.error == null ? 0 : 1;
    } on BackupStartupException {
      // The foreground app holds the lease and runs its own scheduler.
      return 0;
    } catch (_) {
      return 1;
    } finally {
      coordinator?.dispose();
      await lease.release();
    }
  }

  static ({String id, String email, String? subject})? readOwner(String path) {
    if (!File(path).existsSync()) return null;
    final db = sqlite3.open(path, mode: OpenMode.readOnly);
    try {
      final rows = db.select(
          'SELECT firebase_uid,email,recovery_google_subject FROM local_owner_account WHERE id=1');
      if (rows.length != 1) return null;
      final row = rows.single;
      final id = row['firebase_uid'] as String?;
      final email = row['email'] as String?;
      if (id == null || id.isEmpty || email == null || email.isEmpty) {
        return null;
      }
      return (
        id: id,
        email: email,
        subject: row['recovery_google_subject'] as String?
      );
    } finally {
      db.dispose();
    }
  }
}
