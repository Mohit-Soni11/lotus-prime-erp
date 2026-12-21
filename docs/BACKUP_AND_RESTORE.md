# Backup & Restore

Open **Settings → System → Backup & Restore**. The workspace opens above the
sidebar and returns to Settings with Back.

For moving an active company to another laptop, see [Company sync](COMPANY_SYNC.md).
When sync is enabled, restoring a local file pauses cloud uploads until the
owner reviews the replacement. Keep separate recovery copies.

## Local backup

1. Select **Choose Folder**, or keep the default local destination.
2. Select **Back Up Now**.
3. Wait for the local copy to finish verification. A completed file has the
   `.lotusbackup` extension; incomplete work is never listed as a usable backup.

The Google Drive card has an **Also save to Google Drive** switch. With it off,
**Back Up Now** creates a local backup only. With it on, the same action first
creates and verifies a local backup, then uploads that package to the connected
Google account. The status card shows the destination for the next backup.
The switch also applies to scheduled backups; selecting **Google Drive** in
**Backups & Recovery** changes which history is displayed, not the destination.

The package includes both business and owner/shop databases, business
preferences, customer and pledged-item photos, shop identity documents,
supplier attachments and issued invoice documents. Legacy attachments outside
managed directories are copied when their stored references can be resolved.
Issued PDFs from the previous release support directory are copied into the
current archive inside the package, including their revisions. Sales invoices,
paid booking records, and posted return vouchers are compared with the copied
PDF archive. Missing originals or unreadable PDF signatures are listed in the
backup manifest and counted in backup history; the restore preview identifies
affected documents. This warning does not discard the business database.
Files already missing cannot be recreated by a restore. Backups made before
this check remain restorable, but their PDF completeness is unknown.
Linked external files already missing are also counted in backup history and
restore preview.
Database audit JSON is preserved; direct file references and preferences are
rebased to the destination installation during restore.

SQLite snapshots include committed WAL data. Brief write locks cover database
snapshot creation; compression and verification run outside the UI isolate.
From 1.0.21 the app encrypts new local, scheduled, Drive and pre-restore
recovery packages. In Backup & Restore, choose **View recovery key** and
save the displayed key separately before relying on any backup. Keep the
original key for older files when changing Windows profiles or computers.
The owner login password cannot regenerate a lost recovery key. The app
keeps the device key in secure storage. A key entered for a portable restore
does not replace the destination key.

The LOTUSENC1 envelope uses a random 256-bit key, a per-file HKDF-SHA256
salt, AES-256-GCM and authenticated 1 MiB chunks. Restore verifies the
encrypted contents and then checks the ZIP, manifest and both databases.
Older plain archives can still be restored. Existing files, including
previously queued uploads, retain their original protection. The working
directory, OS data folder, pre-upgrade database snapshots and installer
safety copies require protected storage separately.

Use **Check records** for read-only SQLite and foreign key checks plus
invoice, tender, booking and stock reconciliation. A legacy advance with
a short cash or bank posting may include metal. Check the original voucher
before taking any action. No correction is posted automatically.
Google authorization, active login sessions and the backup destination
configuration are not exported in the package.

## Closing the desktop app

With an active owner session, closing the window or choosing Exit opens
**Back up and close**. Cancel returns to the app. Choose a reachable folder
and **Local Backup & Close** to work without internet. When Google Drive
backup is enabled this leaves a pending upload. **Local + Drive & Close**
tries the upload immediately. A failed upload offers a retry or a local
exit. Both choices retain the verified local archive, including when the
regular schedule uses Drive only. Check warnings for missing original files.
Forced termination and power failure can bypass the dialog.

An unchanged, verified latest local copy in the same destination can be
reused. Changed records or documents create a new complete recovery point.
History grows with changes. Monitor disk and Drive space. Keep at least one
verified copy outside the PC and save the recovery key separately.

## Automatic schedules

An installation without saved settings or backup history defaults to daily
local backups at 18:00 local time. The first eligible sign-in can run a
catch-up copy. Existing saved schedules, including manual mode, are retained.
Settings > Storage & Maintenance checks the latest recorded local file against
its saved SHA-256 hash. This check does not replace a recovery test.
Keep a verified off-device backup and its recovery key separately. Cache
cleanup excludes saved archives, recovery copies and business data.

- **Manual only** disables scheduled snapshots. Pending uploads can still retry.
- **15, 30 or 60 minutes** provide shorter recovery intervals during billing.
- **Daily:** choose a local time.
- **Weekly:** choose weekday and local time.
- **Monthly:** choose day and local time. Day 29–31 falls on the month's final
  day when necessary.

Click **Save Schedule**. The scheduler checks on authorized application startup
and once a minute while the application is open. A missed period runs once on
the next authorized startup; it does not manufacture historical snapshots.
In an installed Windows release, the owner can enable **Back up when Lotus
ERP is closed**. Windows Task Scheduler checks every five minutes while
the Windows user is logged in. It needs the original Windows secure store,
an available destination and an awake PC. The foreground app and scheduled
worker use the same exclusive lease. Debug builds skip task registration.

With local backup enabled, the app creates and verifies the local copy even
when Drive is disconnected before a scheduled run. Drive-only jobs require
a linked company account before staging a copy. A failed Drive upload keeps
that file, shows a retry state, and retries while the application remains open
with Drive backup enabled. **Retry Upload** also retries the existing file
without taking another financial snapshot. Existing backups are not
automatically deleted.

## Connect a Google account

The developer's Google application identity is configured in the local build
settings. Initial account sign-in, account identification and the private Drive
backup listing have been verified in the development build. A live business
backup upload and restore have not been performed during this setup.

1. Select **Connect Google Account**. Use the external browser to sign in and
   approve the requested backup permission.
2. Return to Lotus ERP. The connected account appears in the Google Drive card.
3. Turn on **Also save to Google Drive** when you want manual and scheduled
   backups uploaded to that account. Turn it off for local-only backups.

There is no Google Cloud or JSON-import setup in the customer workspace. A build
with the developer's application identity retains that identity in device secure
storage so subsequent application starts can reuse it. Missing build settings do
not delete a saved Google connection. If neither build settings nor a saved
application identity are available, Google connection is unavailable while local
backup and restore continue to work.

The desktop flow uses loopback redirect, state validation and PKCE. Account
tokens use platform secure storage with separate development and production
keys. Existing connections from the earlier configuration flow are retained
when the application client ID matches. A different application ID requires
connecting again and cannot reuse the previous application's account tokens.

### Developer configuration before release

This is a one-time application setup, not a task for each customer:

1. Create/select the Lotus ERP project in [Google Cloud](https://console.cloud.google.com/)
   and enable **Google Drive API**.
2. Configure branding, audience and consent. During testing, add the intended
   test accounts. Complete the applicable production publishing requirements
   before distribution; external testing-mode grants can expire after seven days.
3. Create an OAuth client of type **Desktop app**. Web and service-account
   credentials are not supported by this desktop flow.
4. Copy `config/google-drive.example.json` to `config/google-drive.local.json`.
   Fill `LOTUS_GOOGLE_CLIENT_ID` and `LOTUS_GOOGLE_CLIENT_SECRET` with the
   Desktop application's values. This is a Dart build-configuration file,
   not Google's downloaded `installed` JSON. The local file is ignored by Git.
   Never put a user's email, password, account tokens or business data in it.
5. Start the debug app from the project root.

   ```powershell
   flutter run -d windows
   ```

   Debug mode reads the local Drive file and `config/email-recovery.json`.
   Both Windows profiles in VS Code also pass these files at build time.
   Stop and relaunch after changing client settings.
6. `installer/build_windows_installer.ps1` automatically includes that local
   configuration when it exists. Alternatively supply `-GoogleDriveConfig`
   with the path to a build-configuration JSON. Missing configuration, invalid
   keys or invalid values stop packaging before the build. An intentional build
   without Google configuration requires `-AllowLocalBackupOnly`. No JSON
   configuration file is copied beside
   the installed application; the application identity is compiled into it.

Desktop application identity is not an individual customer's login or backup
data. Desktop client values are extractable from a distributed native binary;
they must not be treated as confidential server credentials. Google grants
access only after each user signs in and approves the requested permissions.
Use the same application identity for updates and other installations that
need access to the same private backup area.

Before distributing to public customers, complete the production audience and
branding requirements, including the application's public homepage and privacy
policy. A Google project named "Production" is not proof that OAuth publishing
is in production: verify the actual publishing status in Google Auth Platform.
Testing-mode allowlists are for development and must not become a customer
onboarding requirement.

The public homepage and backup privacy-policy source is in `public_site/`.
The reviewed pages are published at `https://lotus-erp-production-6d7c6.web.app/`
and `https://lotus-erp-production-6d7c6.web.app/privacy.html` on Firebase Hosting's
no-cost Spark plan. Analytics is disabled. These source files are not bundled
with the desktop installer.

Drive authorization uses email, OpenID and Drive app-data access only.
Firebase handles password resets. Check the current publishing and verification status in
Google Auth Platform before distributing the new installer.

Website ownership was verified under `lotusprimeerpcare@gmail.com` on
14 December 2026. The remaining release checks are recorded in
`GOOGLE_DRIVE_RELEASE_STATUS.md`.

Drive access is limited to `drive.appdata`, plus basic account identity. Files
are stored in the app's private `appDataFolder`, not the Gmail inbox or the
ordinary My Drive listing. The same Google application configuration should be
used on other installations that need to access the same backup area. The
application requests no Gmail-message or unrestricted Drive access.

Uploads use resumable chunks and verify the server's file size and MD5. Local
archives and downloaded packages additionally use SHA-256 file checks and
database integrity/schema verification before restore.

Official references:

- [Desktop OAuth](https://developers.google.com/identity/protocols/oauth2/native-app)
- [Drive application data](https://developers.google.com/workspace/drive/api/guides/appdata)
- [Resumable uploads](https://developers.google.com/workspace/drive/api/guides/manage-uploads)
- [OAuth application states](https://developers.google.com/identity/protocols/oauth2/production-readiness/overview)

## Recovery on an empty PC

For a local file, choose company recovery from sign-in. An encrypted
`.lotusbackup` file and its original recovery key are required. File
recovery can run offline. For Google Drive, first verify the Firebase
account, then choose the matching Google account and a backup. Check the
company name, time and any missing files before confirming. This path
requires an empty workspace both at preparation and at restart.

After recovery sign in online. Save the destination PC's recovery key for
new backups. Keep the old key for old files. Drive stores snapshots. Two
independently edited copies of one shop cannot be merged through restore.
Use one active billing PC per company.

## Restore

1. Choose **Restore Local File**, or switch to **Google Drive**, refresh and
   select **Restore** on the required backup.
2. Review its creation time and verification result, including any unavailable
   media. Compare current and saved balances. If the records differ or a
   newer backup is known, acknowledge replacement and type `RESTORE`.
   Restoring an older file can bring back earlier dues and stock. Changes
   made after that snapshot are absent from it.
3. The selected file is copied into a checked staging area. The application
   restarts and applies it before authentication or database startup.
   The app checks the reviewed archive and stops if the business database
   changed after preview. Reopen and review again if this happens.
4. Before replacement, a verified recovery backup of the current installation
   is created. File swaps are journaled. A failed or interrupted apply is rolled
   back before the application can use the databases.
5. Sign in online with the restored company's email and current Firebase password.

Close other/older Lotus ERP instances before restore. Current-version processes
share an installation lease so a second copy cannot write through a restore.
Development builds prepare the restore but require stopping and relaunching
the development app; they do not spawn another `flutter_tester` or debug runner.

## Locations and recovery

Installed builds keep backup metadata and default local copies beneath:

`%LOCALAPPDATA%\Lotus ERP\Backups`

Development uses `%LOCALAPPDATA%\Lotus ERP Development\Backups` and its existing
development database locations. A backup/restore action in one environment does
not select the other environment's files.

- `Local/`: default completed local backups.
- `Recovery/`: verified snapshots taken immediately before a restore.
- `Work/`: temporary package creation/verification.
- `RestorePending/`: a staged restore and original preferences.
- `restore-journal.json`: durable apply/recovery state.
- `last-restore.json`: the most recent restore result.

Do not remove the journal or `.lotus-old-*` / `.lotus-new-*` resources while a
restore is being recovered. Restart the application to allow recovery to finish.
Archive validation rejects traversal, links, encrypted/unsupported ZIP methods,
duplicates, damaged payloads, excessive expansion and unsupported future schema
versions. Restore does not run schema migrations inside the import transaction;
normal application startup performs supported migrations afterwards.
