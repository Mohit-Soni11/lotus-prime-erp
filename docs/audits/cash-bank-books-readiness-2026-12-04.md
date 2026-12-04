# Cash Book and Bank Book readiness audit — 4 December 2026

## Scope and result

Reviewed the cash and bank ledger readers, dashboard totals, source postings, account assignment, source navigation, exports, and the current development database. The requested UI and source-label corrections are implemented. The automated suite and Windows release build pass. A full production sign-off remains pending because one historical digital debit has no bank account assignment, and monetary columns still use SQLite `REAL` / Dart `double` rather than integer minor units.

## Source wiring

| Posting path | Ledger source shown | Destination |
| --- | --- | --- |
| POS sale receipt | Sales Bill | Sales invoice |
| Sales due receipt | Due Collection | Sales invoice |
| Purchase payout | Purchase | Purchase voucher or linked profile |
| Stock funding payout | Stock Purchase | Expense record for the funding transaction |
| Booking receipt | Booking Advance | Linked customer booking |
| Girvi disbursement | Girvi Advance | Girvi account |
| Girvi principal receipt | Girvi Collection | Girvi account |
| Girvi interest receipt | Girvi Interest | Girvi account |
| Girvi recovery | Girvi Recovery | Girvi account |
| Expense | Expense | Expense record |
| Manual income | Recorded income category | Day Book date |
| Customer change / refund | Change Received, Change Returned, or Customer Refund | Sales invoice |

The same source resolver is used in both ledger tables, search, CSV, and PDF exports. Cash Book headings are `Particulars` and `Invoice`. A missing party name displays the posting category; it is not turned into a false profile link. A profile link can only open when the originating record has a linked customer or supplier.

## Current data check

Read-only inspection of the development database at `C:\Users\reyan\OneDrive\Documents\lotus_erp_pro.sqlite` found two active bank accounts, one cash sale receipt, two assigned bank sale receipts, and one unassigned digital expense debit. The last entry has no party name. Bank Summary exposes the unassigned entry for explicit assignment; no account was inferred or changed during this audit. The installed release database was not treated as the active development dataset.

## Verification

- `flutter analyze`: no issues.
- Full `flutter test --reporter compact`: 1,331 tests passed.
- Focused Cash Book, Bank Book, source mapping, navigation, sale, due, purchase, booking, stock funding, and girvi tests passed.
- `flutter build windows --release`: succeeded.
- `git diff --check`: no whitespace errors.

## Remaining sign-off items

1. Confirm the bank account for the historical unassigned debit in Bank Summary. The application cannot know which of the two accounts funded it.
2. Plan a separate, verified migration from SQLite `REAL` / Dart `double` money storage to integer paise. Current posting paths round amounts, but long-term exact arithmetic and migration safety have not been proven for every finance module.
3. Run a final manual pass on a copy of representative business data for invoice/profile links, CSV/PDF output, and backup/restore before claiming complete production readiness.
