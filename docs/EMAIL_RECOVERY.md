# Company email, backup, and password recovery

## Current application behavior

- Create Company uses the entered email as the local owner login. Before the owner record is created, Google verifies that the selected account owns the same email address. Cancelling verification does not create the company.
- The initial Google consent requests `openid`, `email`, and the non-sensitive `drive.appdata` scope. It does not request Gmail sending access. The verified Google subject and email are saved with the owner record; the Drive token is held in platform secure storage, separately for development and production.
- On successful company creation, the Google Drive backup destination is enabled for that installation. The backup schedule is still **Manual only** until the owner selects a schedule. No backup archive exists until Back Up Now or a scheduled run succeeds.
- Backup uploads, cloud history, downloads, and cloud destination selection check that the connected Google account matches the current company. A token left by a previous company cannot receive the new company's backup.
- No customer email address is compiled into the backup integration. The desktop OAuth client ID identifies the Lotus ERP application; each owner authorizes their own Google account and uses their own Drive app-data folder.

## Email OTP limitation

The existing six-digit password-reset OTP implementation is a **legacy Gmail-based flow**. An owner can explicitly choose **Enable Email OTP** in Backup & Restore, which requests the sensitive `gmail.send` scope. The code sends an email from that owner's Gmail account to the same address. Codes expire after ten minutes, allow five attempts, and are stored only in application memory. The offline recovery code remains the fallback.

This is not yet the intended production model for a distributed application. Google OAuth verification is required for public use of `gmail.send`. If the account token is missing, expired, revoked, or held only on another device, an owner who has forgotten their Lotus ERP password cannot reconnect Gmail to receive a code. The UI must not call email OTP ready unless Gmail sending access is actually present.

## Target production flow

1. Lotus ERP's own email service sends an enrollment code to the entered company email. Only a verified code permits the local owner account to be created.
2. The same email is the local login ID and password-recovery destination. The service sends a new, short-lived OTP for password reset; the app verifies it with the service before changing the local password. Enforce resend limits, attempt limits, expiry, and single use on the service.
3. Google Drive connection uses the same email and only the Drive app-data scope. Keep Google tokens on the device and reject a different Google account before cloud operations.
4. Provide a pre-login recovery path on a replacement installation so the owner can authorize the same Google account, retrieve their backup, and restore the saved local company data. The current Backup & Restore screen requires an existing owner session, so cross-device cloud recovery is not yet complete.

The email service needs server-side credentials and a verified sending domain. Never embed its API key or signing secret in the Windows application. A free-tier provider may cover small usage, but a provider account, domain verification, and live delivery test are prerequisites. This architecture cannot be completed by changing Flutter code alone.
