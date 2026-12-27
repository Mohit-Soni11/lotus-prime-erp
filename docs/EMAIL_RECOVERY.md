# Company email, backup, and password recovery

## Windows development

Run `flutter run` from the project root and select Windows if prompted.
Debug builds read `config/email-recovery.json` for both registration and
recovery when neither Firebase setting is supplied. The VS Code profiles and
installer supply both settings at build time. An incomplete override disables
email instead of combining two projects. Release builds never read the
development file at runtime. Restart the app after changing configuration.

## Owner authentication and recovery

Firebase Authentication handles registration, email verification, password
checks, password changes and password reset. Google verifies the selected
company address for enrollment and provides optional Drive app-data access.
Gmail sending is not requested. Use the verified company email to sign in.

- Registration creates one Firebase account per address. If sending the
  verification message fails after sign-up, the owner profile keeps the UID.
  Sign in with the correct password to request verification again.
- Forgot Password requests a Firebase reset even on a PC with no local owner.
  The generic response does not confirm account existence or email delivery.
  Open the latest password reset email
  and choose a new password on Firebase's hosted page. No link paste,
  local synchronization, offline code or 24-hour app deadline is required.
- Password sign-in checks the email and password online and validates the verified
  account and its Firebase UID. A different Firebase account cannot open this
  shop. Business data and the internal owner ID remain local.
- Windows secure storage holds a refresh token. The app revalidates it on
  startup, during protected backup operations and every five minutes while
  signed in. A rejected session invalidates offline approval when detected.
  Sign out clears the session. Restoring a backup requires a new online sign-in.
- On a private Windows account, sign in with the company password online
  after setup, upgrade or restore. The standard login form accepts the same
  email and password during a network outage. An Argon2id-derived key seals
  a refresh credential with AES-GCM in Windows secure storage, bound to
  the local owner, Firebase UID and email. Normal logout preserves offline
  sign-in. A local password change or restore clears it.
  A disconnected computer cannot learn of a remote reset or revocation
  until it reconnects. Stop using any lost or replaced billing PC.
- A verified account on an empty PC can recover from a saved company archive.
  See [Backup and Restore](BACKUP_AND_RESTORE.md) for recovery keys and steps.
- An owner who enabled [Company sync](COMPANY_SYNC.md) can also transfer
  billing or recover a failed PC through verified online sign-in.
- The shop schema 18 upgrade rebuilds the owner table with profile fields
  only. It removes password and recovery hashes, salts, counters and pending
  reset timestamps. Existing backups may still contain older hashes. Protect
  those copies. Do not open an upgraded database with an earlier app.
- A legacy shop with a verified Google link and no pinned UID needs an
  existing verified Firebase account for the linked address. The first
  successful sign-in pins its UID. For old profiles with no linked email or
  identity, migration stops and rolls back. Arrange owner verification before
  upgrading. Never bind a shop solely by typing a new email address.

Firebase sets the lifetime of the reset link. Do not log or share the URL.
The optional email design in `config/email-templates/password-reset.html`
is separate from Firebase's live template. The default hosted reset action
works without a custom template.
