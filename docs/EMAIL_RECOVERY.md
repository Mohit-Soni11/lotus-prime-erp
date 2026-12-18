# Company email, backup, and password recovery

## Windows development

Run `flutter run` from the project root and select Windows if prompted.
Debug builds read `config/email-recovery.json` for both registration and
recovery when neither Firebase setting is supplied. The VS Code profiles and
installer supply both settings at build time. An incomplete override disables
email instead of combining two projects. Release builds never read the
development file at runtime. Restart the app after changing configuration.

## Current application behavior

- Create Company uses the entered email as the local owner login. Before the owner record is created, Google verifies that the selected account owns the same email address. The same email/password is also registered in the production Firebase Auth project and Firebase sends its verification email. Firebase's global email uniqueness prevents that email from creating a second Lotus ERP company on another installation. Cancelling verification does not create the company.
- The initial Google consent requests `openid`, `email`, and the non-sensitive `drive.appdata` scope. It does not request Gmail sending access. The verified Google subject and email are saved with the owner record; the Drive token is held in platform secure storage, separately for development and production.
- On successful company creation, the Google Drive backup destination is enabled for that installation. The backup schedule is still **Manual only** until the owner selects a schedule. No backup archive exists until Back Up Now or a scheduled run succeeds.
- Backup uploads, cloud history, downloads, and cloud destination selection check that the connected Google account matches the current company. A token left by a previous company cannot receive the new company's backup.
- Google tokens are stored separately from the local company database. When no owner account exists at startup, a leftover Google connection is removed. After sign-in, a connection that does not match the current company is cleared before it is shown in Backup & Restore.
- No customer email address is compiled into the backup integration. The desktop OAuth client ID identifies the Lotus ERP application; each owner authorizes their own Google account and uses their own Drive app-data folder.

If Firebase registration or the verification-email request fails, the local owner record is rolled back and the company is not created. A duplicate Firebase email is reported as "This email is already registered" rather than creating a second local account.

## Email reset-link behavior

Forgot Password requests a Firebase PASSWORD_RESET email for the linked owner.
The Firebase-hosted page accepts the new password. No Gmail consent, link
pasting or email OTP is involved. The separate sign-in link method is for
email enrollment only. Old sign-in messages cannot reset a password here.

Sign in online on the requesting computer within 24 hours using the new
password. This window is for local synchronization, not link validity.
For a pending reset only, a local password mismatch triggers a Firebase
password check and authenticated account lookup. The verified email and
stored Firebase UID must match, and passwordUpdatedAt must postdate the
request. Earlier Google-linked installations without a UID bind it on
successful verification. The local hash and reset marker are updated together.
Until this sync, the previous local password still works. No credentials or
reset links are stored in the pending marker. Normal login remains offline.

The optional HTML template is in `config/email-templates/password-reset.html`.
Use the Firebase reset template with subject "Reset your Lotus ERP password".
If Firebase refuses customization, the default password reset email works
with the same handler. Do not change the global email action URL.

The Firebase provider controls the server-side action-code expiry. Lotus ERP
must still reject malformed, mismatched, expired, or already-used links and
must never log the link contents.

## Alternative centrally delivered flow

1. Lotus ERP's own email service sends an enrollment code to the entered company email. Only a verified code permits the local owner account to be created.
2. The same email is the local login ID and password-recovery destination. The service sends a new, short-lived OTP for password reset; the app verifies it with the service before changing the local password. Enforce resend limits, attempt limits, expiry, and single use on the service.
3. Google Drive connection uses the same email and only the Drive app-data scope. Keep Google tokens on the device and reject a different Google account before cloud operations.
4. Provide a pre-login recovery path on a replacement installation so the owner can authorize the same Google account, retrieve their backup, and restore the saved local company data. The current Backup & Restore screen requires an existing owner session, so cross-device cloud recovery is not yet complete.

The email service needs server-side credentials and a verified sending domain. Never embed its API key or signing secret in the Windows application. A free-tier provider may cover small usage, but a provider account, domain verification, and live delivery test are prerequisites. This architecture cannot be completed by changing Flutter code alone.
