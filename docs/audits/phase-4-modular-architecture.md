# Phase 4 architecture review

## Where to make changes

| Area | Entry point | Responsibilities |
| --- | --- | --- |
| Database | `lib/database/db/app_database.dart` | Connection, schema version, lifecycle and upgrade order. Historical steps live in `migrations/`, schema checks and repair routines in `schema/`. |
| Checkout | `lib/repositories/sales_orders/pos/pos_checkout_repository.dart` | Owns the transaction for issuing or editing a bill. `checkout/` contains invoice numbering, amounts, line mapping, stock, ledger entries and reversals. |
| POS | `lib/logic/sales_orders/sales_pos/` | The billing and invoice controllers keep their public APIs. Private Dart parts group customer selection, stock lookup, payments, invoice previews and export. |
| Inventory | `lib/features/stock/shared/` | The grade controller prepares stock data. The repository runs parameterized queries and maps rows. Screens group units for display. |
| Accounting | `lib/repositories/finance/bank_book/` | Source lookups resolve bills, orders, loan tickets and purchase vouchers. The UI chooses a route and handles missing sources. |
| Authentication | `lib/features/authentication/` | Domain contracts, session management and storage adapters. Legacy service imports forward to the feature to keep existing callers working. |

## Changes to review

The same posting routine writes line items, trade-ins, stock movements, payments and the issue snapshot for both new and edited sales. Editing passes the already received amount forward. Reversals, duplicate checks and edit audit records stay inside the original transaction.

The schema remains at version 83. The database runs the four historical migration groups in order, then applies the existing final guards and v83 archive transaction. New installations and upgrades retain their original lifecycle callbacks.

Private Dart parts share a library and its private state. They keep widgets, report sections and migration steps close to their callers. Independently reusable queries and services use separate libraries. Some legacy screen constructors still accept a database for injection, and several policies consume typed Drift records.

## Checks

- `dart analyze`
- `flutter test --no-pub test/project_architecture_test.dart`
- `flutter test --no-pub test/gold_stock_pos_inventory_e2e_test.dart`
- `flutter test --no-pub --concurrency=4 --timeout=2m`

The architecture test checks handwritten production files for a 500-line limit, common direct database calls in presentation and domain code, and UI imports in lower layers. These checks scan source lines. Review indirect dependencies separately.

The gold stock test uses an isolated in-memory database. It checks grade, batch, HUIDs, cost and source links before and after checkout. No production shop history is required. Installer packaging and version changes are outside this phase.
