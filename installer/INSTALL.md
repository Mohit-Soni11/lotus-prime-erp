# Lotus ERP for Windows

## Windows installer

Build the installer on a Windows development machine with Flutter, Visual
Studio with the x64 Visual C++ redistributable files and Inno Setup 6.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\installer\build_windows_installer.ps1
```

Only `dist/Lotus Installation.exe` is distributed. Build checksums and notes
are stored under `build/installer`. Copy that
single file to the target Windows laptop, run it, then launch Lotus ERP from
the Start menu. At first launch, create the owner account, verify its email,
and enter the shop profile and metal rates.
Email verification and online recovery need an internet connection.

The installer contains only the compiled application executable, DLLs, and
Flutter assets. It contains no shop profile, stock, rates, invoices, or
database files. A Windows user who has never run a production Lotus ERP build
starts with a fresh account and empty business records. Development records
are stored separately and are not imported into the installed application.

Release compilation reads `config/email-recovery.json` and the developer's
`config/google-drive.local.json` as build inputs. Packaging blocks the raw files. After signing in, the owner can connect a
Google account in **Backup & Restore** after confirming the current Firebase
password. Firebase handles sign-in and email password resets independently of
Google Drive. A verified billing PC can use the standard login form offline.
Check Account & recovery for the linked Google account and mobile.

The old development shop database lived under `.dart_tool`, where
`flutter clean` could remove it. Development builds now keep that database
in their application-support directory. The installer build script cleans
only generated Release output. For distribution use the publisher signing
configuration below and pass the `-RequireSigned` switch.

## Desktop and printing

The wizard shows one install folder. Fresh installs preselect the **Lotus ERP**
desktop shortcut. Regenerate the icon and wizard artwork with
`installer/scripts/build_brand_assets.ps1` if the original Gold Lotus Clean
logo changes. Verify the logo on the installed shortcut and taskbar.

Install the printer in Windows and load the matching paper. The invoice picker
uses the document size by default. Turn on **Printer Driver Settings** to use
the device's tray and paper defaults. Confirm a real sample on each A4 and
thermal device before billing. A submission message only indicates handoff.
If output is uncertain, check the print queue before reprinting the saved bill.
PDF destinations save a file. Changes to printing leave the issued PDF intact.

## Data and updates

For a fresh installation choose a local drive, then optionally select a
parent folder. The wizard displays one install folder. Choosing D gives
`D:\Lotus ERP`. Selecting the Windows drive itself uses
`%LOCALAPPDATA%\Programs\Lotus ERP` so the Windows account can write there.

- `Application\` holds replaceable binaries, libraries and Flutter assets.
- `Business Data\` holds databases, issued invoices, photos and attachments.
  The application claims this folder on first start.
- `Recovery\Previous-<id>\` retains original records after migration. Never
  treat this directory as cache. Standard uninstall preserves these originals. Full uninstall removes the copy matching the active installation ID.

During an upgrade the previous managed sibling folder or default system-drive
data folder is eligible for transfer. Setup first creates a verified copy
and writes a transfer request. On first start, Lotus ERP takes the application
lock, stages and verifies the data, updates file references in the copy, checks
SQLite integrity and switches the storage layout. The old folder is renamed
into Recovery. The journal allows a restart after interruption. Keep space for
both the staged data and the pre-update backup. Custom or unmanaged paths
continue in place. Missing, conflicting or mismatched managed roots stop the
operation. Recover missing settings from a verified copy before proceeding.

The Windows profile holds storage metadata, preferences and independent
backup files. Keep the backup recovery key and an up-to-date copy off the PC.
Deleting a whole Lotus ERP folder, formatting a drive or resetting Windows can
destroy local data. Ordinary cleanup of temporary files targets separate files.

**Settings > Storage & Maintenance** shows database status, local backup
checksums, recorded sizes and disposable files. Recognized sessions in
`%TEMP%\Lotus ERP Cache` contain shared PDFs, photo edits or temporary cloud
downloads. The app checks them at startup and every six hours while running.
Choose 1, 3 or 7 days of retention. Manual cleanup uses the same age threshold.
Linked, mixed, unrecognized and older untagged folders are skipped. Finish
active shares and restores before running Windows cleanup.

The installer bundles the required Visual C++ runtime DLLs. Installing a later version with the same AppId
replaces application files and keeps the data directory. The owner's session
is restored only after online validation of its protected refresh token. The
password itself is never stored as a session value.

For an update, save any open bill, leave full screen with Esc and close the application with its title-bar X. Run the new setup under the same Windows account. Setup detects
the previous installation, reuses its program folder, and offers **Update**.
Do not uninstall the previous version first.

Before replacing application files, Setup copies the configured Data directory
and `%APPDATA%\Lotus ERP\Lotus ERP` (preferences and protected session) into
`%LOCALAPPDATA%\Lotus ERP\Backups\before-<version>-<timestamp>`. Every copied
file is verified with SHA-256. A `backup-complete.txt` record identifies a
successfully verified backup. Backup failure or an open Lotus ERP window stops
the update before application files are replaced. Linked data folders require
a separate manual backup; Setup will not silently omit them.

Database migrations run when the updated app starts. Keep the same `AppId`
for every release. Increment `pubspec.yaml` and
the matching application metadata before building a new installer.

Release checks:

```powershell
flutter test tool/verify_installed_update_test.dart --dart-define=LOTUS_VERIFY_INSTALLED_COPY=true
powershell -NoProfile -ExecutionPolicy Bypass -File .\installer\tests\test_update_installer.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\installer\tests\test_storage_choice_installer.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\installer\tests\test_full_uninstall.ps1 -UseReleasePayload
```

The compatibility check opens installed databases read-only and upgrades only
consistent copies under the backup directory. It verifies database integrity
and preserves all existing row values. The installer test uses an isolated
product ID, synthetic records and separate data/settings directories.

The protected session is tied to the Windows user. A data restore to another
computer requires signing in again with the registered Firebase account.

Reinstalling Lotus ERP on a Windows profile that already contains production
data will reopen that data. Setup never deletes it. To start an unrelated new
shop on a different laptop, install under a Windows user profile with no
previous Lotus ERP production data.

## Uninstall

Close Lotus ERP, then go to Windows Settings > Apps > Installed apps >
Lotus ERP > Uninstall. Install the updated release first if an older
uninstaller is still registered.

- **Standard** is the default for interactive removals and the only mode
  for silent removals. It removes program files, shortcuts and recognized
  temporary sessions. Reinstall with the same Windows account to use the
  existing business records and settings.
- **Full** shows the proposed folders. Keep a verified external backup and
  its recovery key separately first. Type **DELETE**, click **Delete local data
  and uninstall** and confirm the Windows prompt. This deletes the active
  managed business folder including its attachments, the matching migration
  recovery copy, the local Backups folder including update copies, storage
  metadata, preferences, saved sign-in and local keys. Any personal files
  inside the listed business or backup folders will be lost too.
- Online accounts, Google Drive, separately stored external copies, development
  databases and unrelated files outside the listed folders are left alone.
  Full uninstall uses ordinary file deletion.
- A missing drive, mismatched identity, transfer in progress, pending restore,
  linked folder, locked file or unrecognized custom location can block Full
  removal. Reopen Lotus ERP to complete pending work. Standard remains
  available. Inspect any errors before reinstalling.

Per-module drive choices are not yet offered. Sales, girvi, finance, stock and
customer records still share one SQLite database, so moving only PDFs and
photos would not move the underlying module records.

## Publisher signing

Set `LOTUS_SIGNING_THUMBPRINT` and `LOTUS_TIMESTAMP_URL` for an installed,
trusted code-signing certificate issued to Lotus ERP and its RFC 3161
timestamp service. Use `-RequireSigned` with the packaging script for
distribution. The build checks these inputs before touching release output,
signs the application and requests signed setup and uninstaller files from
Inno Setup. The application and setup signatures must pass verification before
the installer checksum is published. Without a configured certificate a
preview build prints a warning and remains unsigned.

Run `installer/tests/test_publisher_signing.ps1` to check invalid configuration
handling. Run `windows/printing/tests/run_resources.ps1` after a Windows build
to test 2,000 cancelled dialogs with simulated printer callbacks.
