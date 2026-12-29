# Metal Valuation Desk audit | Lotus ERP 1.0.52+53

## Verification after fixes

All 230 tests passed in the targeted Windows run across 41 project test files and the standalone audit file. All 13 original probes passed. Static analysis of the changed Dart files and the whitespace check were clean. The checks covered stock intake, POS checkout and editing, posted full and partial returns, voided vouchers, discounted sales, stock allocation, linked batches, grade and unit labels, live updates, invoice navigation and layout at multiple desktop widths. A separate read-only comparison used an in-memory copy of the two existing development invoices. All 48 reconciliation checks passed. No live sale, return, migration or installer update was performed.

The desk computes gross profit from discounted selling value excluding GST and the allocated stock cost. Original invoices are preserved. New sales record the resolved lot and fine weight when available. For historical lines without a unit ID, the report only infers a link if the stock item and metal identify a single unit. Lines without a known positive cost remain outside the cost audit. A walk-in bill can open the archived original PDF directly. The navigation test checks row selection, not a live document preview.

## Original investigation before fixes

**Original decision** — Resolve the return and batch discrepancies before relying on the desk for net sold value or profit. These checks used synthetic records and in-memory Drift databases. No changes were made to the app, installer or business records.

## Scope

Settings → Metal Valuation Desk → metal → grade or item group → batch → available and sold rows. The desk reads stock and posted sales for reporting. Daily rate entry and price setting are separate. The audit exercised repository and controller methods, routing tests and Flutter panel layouts. It did not operate the installed app against a live shop.

## Results and suggested order of work

| Priority | Observation | Action |
| --- | --- | --- |
| 1 | Full return of a 10 g unit with cost ₹8,000 and sale value ₹10,500 restored one available unit and marked the bill RETURNED. The desk still counted one sold unit, ₹10,500 sold value and ₹2,500 profit. | The sold queries exclude VOID but do not offset posted returns. Share a net calculation across totals, grades, batches and detail. Preserve original sale history, label gross sales separately and test partial and reversed returns. |
| 1 | Direct Diamond intake showed two rows totalling 9 g and ₹9,000. Filtered detail returned zero. Title-case Gold, Silver, Platinum and Diamond failed, uppercase GOLD worked. Mixed casing also produced duplicate metal cards. | Normalize metal identifiers before grouping, joining and filtering. See metal_valuation_stock_rows.dart and metal_valuation_breakdown.dart. |
| 1 | With 130 batches, the grade list returned all 130. The snapshot contained 80 batch summaries and 120 available rows. Selecting the oldest batch yielded no items. | Apply the selected batch in SQL before limits and paginate history. The screen currently filters an already limited result. |
| 1 | A POS silver sale linked by stock item and SKU without an explicit unit ID showed the correct ₹1,300 cost and ₹6,750 profit on ₹8,050. The audit said “Not recorded” and the source batch showed 0 g sold. The remaining 80 g cost ₹5,200. Replacing the line restored 100 g and ₹6,500. | Preserve the resolved unit or allocation when posting. Trace historical movements only when unambiguous. Do not infer the batch from a product name. |
| 2 | A 90% test unit with 9 g fine weight per 10 g was labelled 22KT (91.6%). Sold earrings appeared as 2 pcs in the breakdown and 2 pairs in the audit when available stock used pieces. | Show actual purity next to any rounded category. Keep available and sold measurements separate, and group mixed units. |
| 2 | An isolated SQL update of unit cost from ₹8,000 to ₹8,888 stayed stale after 500 ms. Refresh returned ₹8,888. | Check write notifications and watcher dependencies. This does not establish a refresh failure for every normal sale. |
| 2 | Metal Performance overflowed vertically by 9 pixels at 1024 and 1280 logical pixels. Widths 960, 1366, 1440 and 1920 passed at 768 height with Segoe UI and LotusTheme.workspace. | Adapt grid height or column count to text wrapping. See metal_valuation_breakdown_panel.dart near line 84. |

**Code review only** — For walk-in sales without a customer ID, the linked invoice and customer handlers return immediately. Verify a direct bill preview by bill ID and disable unavailable customer actions. Sales without a positive cost basis are filtered from cost-based reporting. Clarify coverage when comparing against total POS revenue.

## Reproduction

Run from the project root on Windows with Segoe UI installed.

```powershell
flutter test --no-pub --concurrency=3 test/settings_metal_cost_analyser_route_test.dart test/metal_valuation_repository_test.dart test/metal_valuation_live_refresh_controller_test.dart test/metal_costing_rate_conversion_test.dart test/stock_intake_valuation_controller_test.dart test/return_reversal_repository_schema_test.dart test/pos_checkout_repository_test.dart test/direct_stock_intake_repository_test.dart
flutter test --no-pub -r expanded docs/audits/metal_valuation_1_0_52_probe_test.dart
```

The eight existing suites passed 65 tests in two runs. The standalone audit file produced 4 passes and 9 expected failures on this build. Two checks cover the same casing issue and two widths expose the same overflow. Static analysis of the probe was clean. The separate POS check used the existing “updateSale restores partial lot cost” fixture with desk snapshots immediately after finalizeSale and updateSale. The POS observations and walk-in review are outside the 13 probe assertions.
