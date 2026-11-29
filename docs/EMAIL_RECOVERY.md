# Company email, backup, and password recovery

## Current application behavior

- Create Company uses the entered email as the local owner login. Before the owner record is created, Google verifies that the selected account owns the same email address. Cancelling verification does not create the company.
- The initial Google consent requests `openid`, `email`, and the non-sensitive `drive.appdata` scope. It does not request Gmail sending access. The verified Google subject and email are saved with the owner record; the Drive token is held in platform secure storage, separately for development and production.
- On successful company creation, the Google Drive backup destination is enabled for that installation. The backup schedule is still **Manual only** until the owner selects a schedule. No backup archive exists until Back Up Now or a scheduled run succeeds.
- Backup uploads, cloud history, downloads, and cloud destination selection check that the connected Google account matches the current company. A token left by a previous company cannot receive the new company's backup.
- Google tokens are stored separately from the local company database. When no owner account exists at startup, a leftover Google connection is removed. After sign-in, a connection that does not match the current company is cleared before it is shown in Backup & Restore.
- No customer email address is compiled into the backup integration. The desktop OAuth client ID identifies the Lotus ERP application; each owner authorizes their own Google account and uses their own Drive app-data folder.

## Email OTP behavior and limits

Forgot Password accepts the linked company email. If Gmail sending permission is missing, it opens Google sign-in and asks for the sensitive `gmail.send` scope. It verifies that the selected Google account has the same email and subject saved for the company before sending a six-digit code from that mailbox to itself. The owner may also grant this permission in Backup & Restore before needing a reset. Codes expire after ten minutes, allow five attempts, and are stored only in application memory. The offline recovery code remains the fallback. Closing Lotus ERP before completing the reset discards the pending code.

This is an owner-authorized Gmail flow. It requires no custom mail server or sending domain, but Google OAuth verification is required for public use of `gmail.send`. The Gmail API must also be enabled for the OAuth project. A new installation needs the company account data restored before its saved linked email and Google subject can be checked. The UI must not claim a code was sent until Gmail confirms the send request. An accepted Gmail request does not by itself prove inbox delivery; verify that with a live account.

## Alternative centrally delivered flow

1. Lotus ERP's own email service sends an enrollment code to the entered company email. Only a verified code permits the local owner account to be created.
2. The same email is the local login ID and password-recovery destination. The service sends a new, short-lived OTP for password reset; the app verifies it with the service before changing the local password. Enforce resend limits, attempt limits, expiry, and single use on the service.
3. Google Drive connection uses the same email and only the Drive app-data scope. Keep Google tokens on the device and reject a different Google account before cloud operations.
4. Provide a pre-login recovery path on a replacement installation so the owner can authorize the same Google account, retrieve their backup, and restore the saved local company data. The current Backup & Restore screen requires an existing owner session, so cross-device cloud recovery is not yet complete.

The email service needs server-side credentials and a verified sending domain. Never embed its API key or signing secret in the Windows application. A free-tier provider may cover small usage, but a provider account, domain verification, and live delivery test are prerequisites. This architecture cannot be completed by changing Flutter code alone.
