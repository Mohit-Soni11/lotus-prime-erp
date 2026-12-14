# Configurable storage and complete uninstall design

Status: the installer and app now support a selected default business-data
folder for fresh installs. Existing data remains at its prior location. The
module database split, module overrides and cross-module availability states
are deferred, so no per-module drive choice is exposed. Module records remain
in shared SQLite databases; separate customer folders for each transaction
have not been implemented.

Disposable attachments and crop previews are stored under the operating
system's `Lotus ERP Cache` temporary folder, organized by purpose. Windows
Temp cleanup can remove these copies without erasing authoritative records.
The app removes session folders older than one day at startup. Full uninstall
also removes the managed cache; Standard uninstall keeps business data.

## Existing-installation constraints

- The Inno Setup installer allows a program directory choice on a fresh install
  but uses the previous program directory on update.
- Existing installations store both SQLite databases and managed documents
  under `%LOCALAPPDATA%\Lotus ERP\Data`; local backups use a sibling `Backups`
  tree. The revised source preserves this location on upgrade.
- Preferences and protected Google/session tokens also exist under the Windows
  user's Roaming application-data directory.
- Sales, girvi, customer, stock and finance tables share the main SQLite file.
  Splitting only photos and PDFs would not move the module's actual records.
- The previously distributed uninstaller removes installed program files but
  leaves application-created records, local backups and preferences.

## Target layout

The setup wizard must separately choose the program folder, a default business
data root, and optional module overrides. The default data root holds company
identity, shared customer/account references, and modules without an override.
Every override holds that module's authoritative records and managed documents,
not just a copy of its media. User-selected drives may be removable.

A small per-user storage manifest records the schema version, installation and
company identifiers, selected roots, volume identity, and app-owned paths.
The manifest stays under the user's application-data directory so the program
can find its data even when a selected drive is absent. The manifest must not
contain passwords, OAuth tokens or business records.

Folder names use stable record IDs and readable document numbers. Customer names
may be shown as a sanitized alias, but are never the identity or sole lookup
key: names and phone numbers change and can collide. Transactional records stay
in databases; issued PDFs and attachments live in predictable module, category,
year and record folders. A customer dossier is a view over linked records, not
a second editable copy of the same financial transaction.

Example, with user-chosen drives rather than fixed drive letters:

```text
<program folder>\lotus_erp.exe
<default data root>\Core\...
<default data root>\Shop\...
<sales root>\Sales\Normal\<year>\<invoice-id>\...
<sales root>\Sales\GST\<year>\<invoice-id>\...
<girvi root>\Girvi\<year>\<ticket-id>\...
<backup root>\...
```

## Drive availability

Before any database or file is opened, compare the configured volume identity
and path with the connected volume. Never silently create an empty replacement
at the same drive letter or fall back to C:. A missing module volume puts that
module into an unavailable state with a reconnect/retry action; reconnecting
the same volume reopens the authoritative data. Operations and cross-module
reports that depend on missing records show an incomplete-data state and are
blocked. Other available modules continue when their own transactions do not
require the disconnected module.

## Safe migration and backup

Upgrades preserve existing paths until a dedicated migration completes.
Changing a root requires closing writes, a verified whole-installation backup,
enough space and write permission on the target, staged copy/migration of the
affected database tables and files, count and checksum checks, reference
relocation, and an atomic manifest switch. Any failure leaves the prior root
active and recoverable. Database WAL sidecars and in-flight restores must be
handled explicitly. Backup/restore must enumerate all selected roots and let
the user remap drives on another computer.

## Uninstall choices

Standard uninstall removes the application binaries, shortcuts and installer
registration while retaining business data for reinstall or migration. Complete
uninstall first presents the exact app-owned paths it will erase, offers a
verified export, then removes managed data on every selected drive, local
backups, preferences, protected local tokens and the storage manifest. It must
never delete a drive root or an unrelated shared folder. A disconnected volume
cannot be erased; the uninstaller must report it as pending rather than claim a
complete wipe. User-exported documents and cloud backups remain untouched. A
user-selected backup destination is erased only for files that the app's catalog
and ownership marker identify as its own; unrelated files remain untouched.

## Delivery sequence

1. Establish and test the storage manifest, path validation and volume checks.
2. Add setup wizard choices and safe first-install initialization.
3. Split module-owned records from the shared database with application-level
   cross-module integrity, then migrate existing installations.
4. Route all PDFs, photos and attachments through the selected module roots.
5. Update backup/restore, availability states, cross-module reports and
   settings for later path changes.
6. Add standard and complete uninstall flows with path inventory and verified
   cleanup.
7. Verify fresh install, upgrade, drive removal/reconnection, migration
   rollback, backup/restore and both uninstall modes on isolated test profiles.

Completed checks: 11 storage/bootstrap unit tests, a fresh-install choice
fixture, a legacy update/verified-backup fixture, test-only Full uninstall
fixtures for both legacy and selected external roots, and a Windows release
compile. The interactive Full-uninstall dialog, a full backup/restore cycle on
a selected drive, module database migration and disconnected-module UI still
need end-to-end verification before replacing the public installer.
