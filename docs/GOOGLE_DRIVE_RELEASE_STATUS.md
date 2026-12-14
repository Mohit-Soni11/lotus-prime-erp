# Google services release status

Recorded 14 December 2026. This page describes the replacement Google project;
the previous project's status is no longer a release checklist.

## Configured

- Project: `Lotus ERP Production` (`lotus-erp-production-6d7c6`), owned by
  `lotusprimeerpcare@gmail.com`.
- Firebase Hosting: Spark plan, no billing account added. Homepage:
  `https://lotus-erp-production-6d7c6.web.app/`. Privacy policy:
  `https://lotus-erp-production-6d7c6.web.app/privacy.html`.
- Search Console: ownership of the new Hosting URL verified under the Lotus
  account using the meta tag in `public_site/site/index.html`. Keep the tag.
- The public homepage and privacy policy disclose the optional Gmail send
  permission used for owner email OTP. The corrected pages were redeployed
  and returned HTTP 200 on 14 December 2026.
- Firebase Authentication: Email/Password and email-link sign-in enabled.
  The app's email-link configuration is in `config/email-recovery.json`.
- Google Drive API and Gmail API: enabled in the replacement project on the
  default no-cost Standard Tier.
- OAuth: External audience, publishing status **In production**. The new
  `Lotus ERP Windows Desktop` client ID starts with project number
  `803900176990`. Its credentials are in the Git-ignored
  `config/google-drive.local.json`; no account password or user token is in
  that file.
- Declared OAuth scopes: `drive.appdata`, `userinfo.email`, `openid`, and the
  sensitive `gmail.send` scope for optional password-reset OTP.

## Verification and release limits

- Google says the app requires verification. Branding review was started on
  14 December 2026. Google reported that homepage ownership was not yet
  registered; Search Console ownership was verified afterward on the same
  day. Retry the branding issue flow after Google's stated 24-hour propagation
  period, then submit data-access verification after branding is approved.
- Users may see an unverified-app warning and the 100-user cap applies to
  unapproved sensitive scopes. **In production** is a publishing state, not
  Google's approval of the brand or Gmail permission.
- A real Google sign-in, Drive backup, and inbox delivery test have not yet
  been completed with the replacement client. Do not describe OTP or backup
  as end-to-end verified on the new project until those tests succeed.
- The current OTP flow sends from the company owner's own Gmail account to
  that same verified inbox after the owner grants `gmail.send`; it is not a
  central mail service sending from the Lotus support address.
- Version `1.0.9+10` was built into `dist/Lotus ERP installation.exe` with the
  replacement configuration and passed installer checksum and local tests.
  Previously installed builds retain their bundled configuration until updated.

No old Google account or project credential is required by the replacement
configuration. Do not delete the former project or account until a new
installation and recovery path have been tested successfully.
