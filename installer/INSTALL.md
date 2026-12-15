# Lotus ERP for Windows

## Windows installer

Build the installer on a Windows development machine with Flutter, Visual
Studio C++ tooling, and Inno Setup 6:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\installer\build_windows_installer.ps1
```

The installer is written to `dist/Lotus ERP installation.exe`. Copy that
single file to the target Windows laptop, run it, then launch Lotus ERP from
the Start menu. At first launch, create the owner account, verify its email,
and enter the shop profile and metal rates.
Email verification and online recovery need an internet connection.

The installer contains only the compiled application executable, DLLs, and
Flutter assets. It contains no shop profile, stock, rates, invoices, or
database files. A Windows user who has never run a production Lotus ERP build
starts with a fresh account and empty business records. Development records
are stored separately and are not imported into the installed application.

The release build includes `config/email-recovery.json` and the developer's
`config/google-drive.local.json`. After signing in, the owner can connect a
Google account in **Backup & Restore** and confirm the local password once.
That verified Google email is then used for Drive backups and password
recovery. An existing Drive connection can be adopted with **Use for password
recovery** in the same panel. Email recovery requires internet access. The
offline recovery flow uses the registered mobile number for company accounts;
older local accounts retain their original saved recovery code.

The old development shop database lived under `.dart_tool`, where
`flutter clean` could remove it. Development builds now keep that database
in their application-support directory. The installer build script cleans
only generated Release output.

## Data and updates

On a fresh install, Setup lets the user choose the program folder and a
separate, empty business-data folder on a connected drive. The defaults are
`%LOCALAPPDATA%\Programs\Lotus ERP` and `%LOCALAPPDATA%\Lotus ERP\Data`.
Both SQLite databases, issued invoices, photos and attachments use the chosen
business-data folder. Setup records the choice; the app claims the folder on
first launch and refuses to create replacement records if that folder later
disappears. Reconnect the drive and choose Retry. Existing installations keep
their current data location; Setup does not silently move their records.
Setup rejects a business-data location inside Windows temporary folders.
The SQLite databases hold the authoritative module records; media and issued
documents use managed subfolders. Separate customer folders for every sales
and girvi record are not part of this release.

Disposable share PDFs, image-crop previews and cloud-backup downloads live in
`%TEMP%\Lotus ERP Cache` (or the Windows `TMP` equivalent), under `Shares`,
`ImageEdits` and `CloudDownloads`. Clearing Windows temporary files may remove
these copies, so finish an active share or restore first. App startup removes
owned cache sessions older than one day. The business-data folder, local
backups and sign-in settings are outside Windows Temp and Prefetch.

The installer also
bundles the required Visual C++ runtime DLLs. These locations are
stable across releases. Installing a later version with the same AppId
replaces application files and keeps the data directory. The owner's session
is restored after reopening the app until **Sign out** is selected. The
password itself is never stored as a session value.

For an update, close the application with its title-bar X; a business-day close
is not required. Run the new setup under the same Windows account. Setup detects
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
```

The compatibility check opens installed databases read-only and upgrades only
consistent copies under the backup directory. It verifies database integrity
and preserves all existing row values. The installer test uses an isolated
product ID, synthetic records and separate data/settings directories.

The protected session is tied to the Windows user. A data restore to another
computer may require signing in again with the local username and password.

Reinstalling Lotus ERP on a Windows profile that already contains production
data will reopen that data. Setup never deletes it. To start an unrelated new
shop on a different laptop, install under a Windows user profile with no
previous Lotus ERP production data.

## Uninstall

The interactive uninstaller offers **Standard** and **Full**. Standard removes
the program and keeps data and settings for reinstall. Full shows the managed
paths and, after a second confirmation, removes the configured business-data
folder, local Lotus ERP backups, temporary cache, preferences and protected local tokens. A
disconnected selected data drive blocks Full uninstall until it is reconnected.
Silent uninstall always uses Standard. Cloud backups and exported files outside
managed Lotus ERP folders are not deleted. Development builds use a separate
storage root and do not write to the production folder. Full uninstall also
removes any legacy `DevelopmentBackups` folder inside the production root after
showing it in the confirmation. A separately selected external
backup destination is also preserved until app-owned files there can be
identified individually.

Per-module drive choices are not yet offered. Sales, girvi, finance, stock and
customer records still share one SQLite database, so moving only PDFs and
photos would not move the underlying module records.

The installer is currently unsigned. Windows may show a publisher warning
until a code-signing certificate is configured for release distribution.
