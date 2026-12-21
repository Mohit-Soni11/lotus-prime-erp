# Lotus ERP project review

**Windows x64 · 1.0.24+25 · 21 December 2026**

## Main finding

A cash ledger of ₹10.00 could be closed with ₹10.01, and a session with ₹10.00 cash could accept ₹9.99 in denominations. The reconciliation card also reported matching balances when cash and bank were each one paisa out in opposite directions. Three isolated tests reproduced these cases before the fix.

The old checks subtracted binary floating-point values before comparing with 0.01. For example, 10.01 minus 10 evaluated to 0.009999999999999787. The corrected checks convert each amount to integer paise using the existing `RupeePrecision` policy. This keeps harmless calculation noise from blocking a valid close. The fix changes the checks used for new closures and export validation. Historical balances, snapshots and database schemas are unchanged.

## Review coverage

The initial source inventory covered 2,057 handwritten Dart files in the app, 15 feature directories, the shared layers and 331 Flutter test files. The revised app has 2,060 handwritten Dart files and 335 test files. The scan followed imports, exports and library parts and excluded generated Drift code. Manual tracing focused on startup, route construction, record lookup, posting boundaries and Day Book closing. Automated checks covered the wider app. Import reachability does not establish runtime coverage.

| Area | Implementation and review outcome |
| --- | --- |
| Startup, owner account and recovery | Flutter binding initialization and application launch now share a zone. A failed drive check retries the launch without re-entering main or resetting preferences. Retry keeps the restore flag, blocks duplicate requests and remains reachable in a 320 × 240 window. The README now reflects Firebase sign-in and online session checks. |
| Dashboard, settings and notifications | Ctrl+K or Command+K searches sidebar destinations and the seven settings pages. Settings and search share one navigation function. Exact workspace titles can open while records are loading. A failed database search retains matching shortcuts and offers Retry. Notification polling and acknowledgements are unchanged. |
| Customers and suppliers | Both directories participate in mobile lookup. Supplier results open supplier profiles. The new repository selects only display fields. Mixed matches rotate across directories after exact matches, and punctuation in invoice numbers is literal. |
| POS, bookings, invoices and returns | Checkout and booking conversion retain transaction ownership in the existing repositories. Invoice search keeps the original bill number and month. Review covered existing tests for sales posting, edits, issued copies and reversals. |
| Purchases and inventory | Invalid purchase voucher IDs go to the purchase report. Gold and silver use dedicated intake screens. Diamond and platinum use the shared intake screen. Existing stock tests cover receipt links, HUIDs, transfers and gold and silver checkout. |
| Girvi and collections | Ticket matches can surface alongside busy invoice and customer lists. Invalid ticket IDs return to the Girvi ledger. Existing interest, release, notice, recovery, payment and due tests remain in the verification run. |
| Finance, business day and reports | Amount comparisons now use the same paise policy in the closing controller, reconciliation display, saved opening checks, session snapshot, permanent day lock and export validation. Cash and bank cannot cancel each other out on screen. Metal weight tolerances remain separate. |
| Taxes, print templates and documents | Existing GST and document tests ran. No tax policy, print format or historical document was changed. Printer hardware and live filing were outside this review. |
| Storage, backup and release | Business schema 83 and shop schema 18 remain unchanged. The existing installer scripts were exercised with synthetic files and temporary product identities. No live database was needed. |

Malformed, non-positive and out-of-range record IDs on customer, supplier, Girvi and voucher routes now redirect to the corresponding list. A valid but missing record still follows the existing detail screen's behavior.

## Performance

The existing benchmark now measures workspace search. It seeds an in-memory SQLite database with 10,000 customers, 10,000 suppliers, 3,000 invoices, 50,000 gold units and linked purchase HUIDs. Each operation warms up once and runs five timed iterations.

| Operation | Median |
| --- | ---: |
| Dashboard customer count | 0.752 ms |
| Workspace query for 1000 | 11.834 ms |
| Customer directory opening | 29.953 ms |
| Supplier directory opening | 1.489 ms |
| Exact HUID lookup | 0.538 ms |
| HUID suggestions | 31.368 ms |

These are warm repository timings on the development computer. They exclude screen rendering, disk delays and the 220 ms typing debounce. The benchmark does not include a large Girvi population. Literal substring queries still scan text. Measure a high-volume on-disk fixture before introducing a search index or moving database work to another isolate.

## Verification

| Check | Result |
| --- | --- |
| Flutter 3.41.7 and Dart 3.11.5 | Static analysis passed. The formatter found no changes in the 32 edited or added Dart files. |
| Full Flutter suite | 1,527 tests passed in 4 minutes 8 seconds, up from the initial run of 1,512. |
| Additional route catalog test | Passed in a separate run with eight search tests. All 32 sidebar destinations, Settings and four path-based settings entries resolved. |
| Installer configuration | Eight Google Drive build configuration checks passed using synthetic values. |
| Windows setup fixtures | Update blocking, backup preservation, storage selection, retention and scoped uninstall checks passed. |
| Windows x64 | Release compiled with the project's existing build configuration. The installer was compiled separately, leaving the existing distribution folder intact. |

Run the following from the repository root to repeat the application checks.

```powershell
flutter analyze --no-pub
flutter test --no-pub --concurrency=4 --timeout=2m
flutter test --no-pub -r expanded tool/phase_three_benchmark_test.dart
```

## Release decision and remaining work

The supplied installer is an **unsigned review build** at the existing version. It uses the normal Lotus ERP application identity. Running it on a shop PC can update the installed copy. Use a separate Windows test environment with synthetic records for acceptance. This review did not install the review build over a shop, exercise real Firebase or Drive accounts, send print jobs, or certify other platforms.

1. **Before rollout**, test owner sign-in, a full sale and reversal, a printed invoice, backup restore and drive reconnection in a disposable Windows environment. Confirm opening and closing balances on representative records. Assign a unique release version and sign the approved installer.
2. **Financial precision** remains a broader engineering task. SQLite stores several amounts as REAL. Keep the paise comparison policy for settled balances, retain weight and rate precision, and require migration and reconciliation tests before changing stored values.
3. **Maintainability** needs attention at the current 500-line ceiling. Split the 500-line bank book controller by responsibility on its next change. Keep the existing repository layer and feature contracts during incremental moves. Do not remove platform plugins based only on missing Dart imports.
4. **Repository size** includes 296 tracked files in tmp and four archived executables. Move retained artifacts into release storage after checking their provenance. No tracked artifacts were removed in this review.

The matching SHA-256 sidecar was verified against the generated installer. It supports file-integrity checks. The package has no publisher signature.
