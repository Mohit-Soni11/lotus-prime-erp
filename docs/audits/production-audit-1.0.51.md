# Lotus ERP 1.0.51+52 — Windows production audit

28 December 2026 · Working tree based on d20e3018 · Windows x64

**Recommendation — hold broad distribution until the Girvi release check is corrected and retested.** A synthetic ticket could be marked delivered with one paisa still payable. Two backup decisions also disagreed with the movement rules. No real company records, live cloud accounts, product files or installer were changed during the audit.

## What ran

| Check | Observed result |
| --- | --- |
| Dart analysis of lib, test and tool | No diagnostics |
| Flutter suite | 361 suite files discovered, 1,756 passed and one failed in 4 min 49 sec. The failure was the 500-line architecture rule. |
| Independent audit cases | 8 passed and 6 failed out of 14. The six failures cover two Girvi cases, one backup comparison, two checks of the same closing reminder and one synthetic purchase-only check. |
| Realtime Database emulator | 24 additional tests passed in 30 sec. This suite registers no tests without its environment variable, so it ran separately. It used the project rules, loopback traffic and synthetic accounts. |
| Timing tests | Invoice number assertions passed on every dataset. The existing directory, search, stock and dashboard benchmark also passed. |
| Standalone audit files | Dart analysis passed. Both scripts are outside the default test directory. |

Selected passing coverage included 28 POS checkout tests, 18 finance ledger integrity tests, 12 business day tests, 30 Girvi interest repository tests, 50 backup coordinator tests, 13 local authentication tests, 21 in-memory sync tests and 30 POS invoice PDF builder tests. These are subsets of the main suite.

The six business-module restore scenarios covered repeat restore without duplicates, a returned item being sold only once, restoring a final committed sale with zero stock, rollback of a failed restore, changes after approval, and a simulated Drive download. Startup, offline login, unchanged logout, Escape with a dialog, payment allocations and stock adjustments also had passing coverage.

The separate Firebase emulator run covered offline sales, a lost payment acknowledgement, interruption and retry, device handover, mobile recovery, restoration of incremental changes, and compacting a ₹50,000 sale after a verified checkpoint. The Drive side was simulated. The exercise did not contact production Firebase or a real Drive account.

## 1. High priority — delivery allowed with an outstanding Girvi balance

An isolated ₹1,000 ticket accrued ₹50 interest. The repository saved the settlement, refreshed its status, then attempted delivery. Each balance was varied separately.

| Unpaid amount | Status immediately after payment | After status refresh | Delivery saved |
| --- | --- | --- | --- |
| Zero | READY_FOR_DELIVERY | READY_FOR_DELIVERY | Yes |
| ₹0.01 principal | PARTIAL_RELEASE | READY_FOR_DELIVERY | Yes, incorrect |
| ₹0.01 interest | PARTIAL_RELEASE | READY_FOR_DELIVERY | Yes, incorrect |
| ₹0.02 or ₹1 remaining on either component | PARTIAL_RELEASE | PARTIAL_RELEASE | No |

[Payment and delivery](../../lib/repositories/girvi/parts/girvi_repository_payments.dart#L19) uses 0.005 at settlement. [Status refresh](../../lib/repositories/girvi/parts/girvi_repository_status_sync.dart#L33) accepts a balance up to and including 0.01 on each component. The [account detail](../../lib/logic/girvi/girvi_account_detail_controller.dart#L51) and [list controller](../../lib/logic/girvi/girvi_controllers.dart#L56) call this refresh. [Delivery](../../lib/repositories/girvi/parts/girvi_repository_payments.dart#L214) trusts the status without rechecking both balances. This was reproduced at the repository layer. No real ticket was inspected.

**Fix and acceptance test.** Use the shared [RupeePrecision](../../lib/core/domain/rupee_precision.dart) rules and compare balances in paise consistently. Recheck both amounts within the delivery transaction, including for tickets already marked ready. Review previously released exceptions without automatically editing them. Require zero principal and interest after legitimate credits and discounts. Repeat the cases above, a mixed balance, and a stale ready status.

## 2. Medium priority — an empty table can trigger a backup prompt

A newly created, verified local archive matched the original databases. Opening the first business day added one tracking row in `business_day_sessions` and created `finance_session_closures` with **zero rows**. The logout comparison then returned false with no sale, purchase, closing or stock entry. A fresh archive after initialization stayed current on reopening. This is conditional on the baseline predating table creation. The test exercised the same comparison job used on exit, without clicking a live desktop dialog.

[Business day opening](../../lib/features/business_day/data/business_day_repository.dart#L36) requests the [session count](../../lib/features/finance/ledger/data/finance_session_closure_repository.dart#L69). [Movement comparison](../../lib/features/settings/backup_restore/data/backup_movement.dart#L56) ignores the tracking table but includes the empty closure table because the [fingerprint includes table names](../../lib/features/settings/backup_restore/data/restore_balances.dart#L100). [Exit](../../lib/features/settings/backup_restore/presentation/backup_exit_dialog.dart#L58) relies on this comparison.

**Fix and acceptance test.** Initialize closure tables before establishing a baseline. For older archives, compare an absent optional closure table and an empty one as equivalent for movement detection only. Keep real closing rows in the comparison and preserve full restore validation. Verify first open, repeat open, first saved closing, backup and repeat logout.

## 3. Medium priority — a first-backup reminder can miss saved activity

A company was treated as 48 hours old with no complete backup or previous restore. An untouched company stayed silent and a bill produced the expected warning. A saved Day Closing with zero balances changed the business fingerprint but produced no reminder. An independent closure-only fixture gave the same result. A separate purchase-voucher-only fixture also produced no reminder.

The [first-backup check](../../lib/features/settings/backup_restore/application/backup_reminder.dart#L142) omits `finance_session_closures` and checks `purchases` while [purchase entry](../../lib/repositories/purchase/purchase_entry_repository.dart#L71) writes `purchase_vouchers`. Ordinary purchases may also write stock or supplier rows that the scanner already sees. The purchase-only result establishes a coverage gap. It does not show every purchase misses a reminder. No loss of backup contents was observed.

**Fix and acceptance test.** Use the actual transaction tables for the first reminder and agree on one definition of saved activity for reminder and exit. Test 24, 48 and 72 hours with empty sessions, a saved closing, a normal purchase, a voucher alone and a complete subsequent backup. An empty login must stay silent.

## 4. Performance — invoice numbering grows with the full sales history

[Invoice series lookup](../../lib/repositories/sales_orders/pos/checkout/invoice_series.dart#L18) loads every bill. The following are median milliseconds over five measured calls after one warm-up on a synthetic in-memory Flutter test database.

| Bills | Run A | Run B | Correct next number |
| ---: | ---: | ---: | ---: |
| 100 | 3.995 | 4.261 | 101 |
| 10,000 | 252.961 | 257.658 | 10,001 |
| 50,000 | 1,212.869 | 1,190.092 | 50,001 |

Both large runs took about 1.2 seconds for numbering alone. This measures a test build on this machine. Installed checkout latency and real disk performance remain unmeasured. Prefer an indexed series lookup or transactionally reserved counter scoped by company, document type and financial year. Keep uniqueness enforcement and test existing numbers, legacy numbering, simultaneous saves, rollback and financial-year transitions.

## 5. Build quality and release checks

[The architecture guard](../../test/project_architecture_test.dart#L19) reported seven handwritten files above 500 lines. This is a maintainability failure. It did not report a runtime crash.

| File | Lines |
| --- | ---: |
| auth_service.dart | 749 |
| backup_coordinator.dart | 723 |
| backup_restore_screen.dart | 618 |
| standard_policy_pdf_layout.dart | 565 |
| pos_billing_controller.dart | 543 |
| storage_screen.dart | 510 |
| pos_invoice_model.dart | 508 |

Split responsibilities behind existing interfaces, keep the limit and rerun the suite.

The existing `dist/Lotus Installation.exe` reports file version 1.0.51.0. Its Authenticode status was **NotSigned**. Windows can show Unknown Publisher. Verify publisher signing on the final distribution copy. The five existing 1.0.51 release logs reported passing Drive configuration, payload exclusions, signing checks, storage choice, update and uninstall checks. These logs came from the prior build. No reinstall or uninstallation was performed during this audit.

SHA-256 of the installer checked

`2460E608ABBA37261F133F9E1662D34DF596A7A52DA65FC3EFA1B9848D5F5493`

## Reproduction

Run from the project root. The independent [audit tests](v51_audit_probe_test.dart) use temporary databases. Six assertions intentionally express the expected behaviour that fails on this version. The [timing test](v51_invoice_time_test.dart) uses memory only.

```powershell
dart analyze lib test tool
flutter test --no-pub --concurrency=4 -r expanded
flutter test --no-pub -r expanded docs/audits/v51_audit_probe_test.dart
flutter test --no-pub -r expanded --concurrency=1 docs/audits/v51_invoice_time_test.dart tool/phase_three_benchmark_test.dart
```

For the separate emulator run, the audit used a portable Java 21 runtime and Firebase Database Emulator 4.11.2 under the local build directory. Both downloads were checked against the respective package SHA-256 values. The following commands use that directory while it exists. See [sync testing](../COMPANY_SYNC.md) for a fresh environment.

```powershell
$audit = Join-Path $PWD.Path 'build\production-audit-1.0.51'
$env:LOTUS_JAVA = (Get-ChildItem "$audit\java" -Filter java.exe -Recurse | Select-Object -First 1).FullName
$env:LOTUS_DATABASE_EMULATOR = Join-Path $audit 'firebase-database-emulator-v4.11.2.jar'
flutter test --no-pub -r expanded test/company_sync_emulator_test.dart
```

Raw local evidence in `build/production-audit-1.0.51` includes tests.log, summary.csv, final-probe.log, emulator.log, performance-solo.log and invoice-repeat.log. Build cleanup can remove these files.

## Before wider deployment

1. Fix the Girvi release path and both backup decisions. Promote the regression cases into the normal suite and verify that all pass.
2. Address the invoice query and architecture failure. Repeat the benchmark in a release build with a large synthetic database.
3. With a disposable company on two separate Windows machines, verify the signed upgrade, online and offline login, real Google Drive consent and restore, and live sync after an outage. Compare invoice IDs, stock tags, cash, bank, dues, photos and PDFs on both sides. Preserve the originals.
4. Check actual A4 printing, startup and fullscreen behaviour, and controlled interruption during backup and restore on test machines. These physical and live-service checks were outside this local audit.

