# Finance & Ledgers: Production Readiness Audit

**Date:** 3 December 2026  
**Scope:** Expense Book, Cash Book, Bank Book, Day Book, Account Book, stock funding, dashboard cash register, and the payment postings that feed them.  
**Method:** Source and test tracing only. No customer database, installed application, or business record was changed. This report defines the work to do before changing implementation.

## Decision

Finance & Ledgers is the first module to complete. Its main posting paths work and have substantial tests, but the current aggregate balance cannot be fully explained from the account-specific Bank Book UI when noncash entries are unassigned. Error handling, historical reconciliation, monetary representation, and large-ledger verification also remain. This is a production-readiness gap, not evidence that an individual invoice was posted twice.

The acceptance target is a coherent, traceable finance system. A payment should be recorded once as a business event; cash, named-bank, and unassigned-digital projections must have explicit definitions and reconcile to the displayed business total. No expense workflow should require selecting or linking a bank account merely to record UPI or bank-transfer mode.

## Current architecture and verified strengths

- POS, due collections, purchases, expenses, and stock funding post source-linked cash or bank movements. Expense and stock-funding noncash transactions intentionally have a source row plus a bank movement with `account_id = NULL`; the source row is excluded from cash totals by payment-mode filtering. See `expense_repository.dart`, `stock_funding_repository.dart`, and `day_book_money_repository.dart`.
- Day Book builds cash opening from shop opening cash plus earlier cash movements. It builds its noncash opening from bank-account openings plus **all** earlier bank movements. Dashboard Cash Register and stock-funding available balance reuse this Day Book flow. This is a common aggregate calculation, but it currently labels all noncash movement as bank movement.
- Bank Book lists and sums movements for a selected account ID. It therefore does not show unassigned movements. This is correct for an individual account, but the missing unassigned view leaves the aggregate difficult to reconcile from the UI.
- Cash and bank postings are protected by database-backed closed-day triggers. Expense and stock-funding postings use database transactions. Void actions retain source records and a reason. Invoice and expense references are preserved. Existing tests cover these behaviors.
- Focused finance tests run on this audit revision: **38 passed**. The full application suite on the same revision previously passed **1,320 tests**, and `flutter analyze` reported no issues. These results do not replace a real-data reconciliation or a printer/restore rehearsal.

## Findings

| ID | Priority | Evidence | Risk and required outcome |
| --- | --- | --- | --- |
| F1 | High | `ExpenseRepository.saveExpense` writes a noncash bank debit with `accountId: null`; `StockFundingRepository.save` does the same. `DayBookMoneyRepository.fetchRange` sums all bank rows, while `BankBookRepository.computeSummary` filters `account_id = ?`. | The combined Day Book/dashboard balance can differ from cash plus the visible named-bank balances by the net unassigned noncash movement. Provide an explicit unassigned-digital register and a reconciliation equation. Preserve the user's mode-only entry flow. Do **not** silently attach a row to the primary bank account. |
| F2 | High | `ExpenseRepository.fetchExpenses` returns `[]` on database errors and `computeSummary` returns a zero summary. `ExpenseController` treats the returned summary as successful. | A read failure can look like a genuine zero-expense period. Surface a typed load failure in the dashboard and reports; distinguish empty records from unavailable records. Confirm that save/void failures also show a useful reason instead of a generic false result where practical. |
| F3 | High for existing data | The previous finance audit records historical bank receipts whose generic bill reference conflicts with bill payment splits. It also says production data was not certified. | Do not auto-assign ambiguous old payments. Produce a read-only discrepancy report from a SQLite-consistent copy, review against original invoices and bank statements, and apply only supervised corrections with audit history. |
| F4 | Medium | `CashTransactions.amount`, `BankTransactions.amount`, bank opening balance, and bill amounts are SQLite `REAL` / Dart `double`. POS applies paise rounding in its calculator, but representation is not exact across every ledger and report. | Define an audited integer-paise or decimal money boundary. Reconcile old/new totals before and after a separate schema migration. Avoid a broad conversion in the first balance patch. |
| F5 | Medium | `BankBookRepository._computeAccountBalance` reads every transaction for each account. `ExpenseRepository.computeSummary` materializes and sums all period rows on each update. | Add bounded SQL aggregation and paging for large periods. Verify annual reports, exports, and interactive scrolling on a realistic dataset. |
| F6 | Medium | Payment posting is spread over POS checkout, due collection, purchase, expense, and stock-funding repositories. Some are large; `bank_book_left_panel.dart` exceeds 1,000 lines and `bank_book_repository.dart` is about 700 lines. | Introduce a shared finance posting/projection contract incrementally. Extract by behavior with regression tests; preserve transaction boundaries and avoid a sweeping rewrite. |
| F7 | Low | `BankBookRepository.setPrimaryAccount` clears all primary flags and then sets one in two writes, catches an error, and is currently not referenced by the UI. `ExpenseList` and `ExpenseLeftPanel` have no references outside their declarations. | Confirm unused paths, remove dead UI safely, and make any retained primary-account mutation atomic with an explicit result. This cleanup follows financial correctness work. |

### Important correction to the previous audit summary

An `account_id = NULL` movement is intentional in the current product and explicitly tested. It is **not** by itself a duplicate posting or proof that the individual Bank Book is calculating an account incorrectly. The proven gap is that the combined Day Book amount includes this movement while the account-specific Bank Book has no companion unassigned view. A simple example: opening cash ₹1,000, named bank ₹500, then an unassigned UPI expense of ₹200 gives a combined business total of ₹1,300; Cash Book plus the named Bank Book still show ₹1,500 until the unassigned ₹200 is displayed separately.

## Target balance contract

1. **Physical cash** = opening cash + cash receipts − cash payments. Only `CASH` movements affect this value.
2. **Named bank accounts** = each account opening + its assigned credits − its assigned debits. The Bank Book keeps this account-specific meaning.
3. **Unassigned noncash movement** = unassigned UPI, bank transfer, card, cheque, and other digital credits − debits. These entries remain visible and traceable without requiring the operator to select an account.
4. **Business total** = physical cash + sum of named-bank balances + unassigned noncash net. Internal cash-to-bank transfers must net to zero at business-total level. Reports must use this same contract.
5. **Availability policy** must be applied consistently to stock funding and other payment guards. A negative component must not be hidden; any actual payment-limit behavior should use the documented business-total rule and show the contributing values.

This is a proposed accounting projection for the user's existing mode-only workflow. It does not connect to a real bank or initiate a transfer. Legacy data must be classified without guessing a bank account.

## Implementation sequence

### 1. Freeze behavior with reconciliation tests

Create a small financial matrix covering cash, UPI, bank transfer, stock funding, POS sale, due collection, void, and day close. Assert the source row, posted movement, named account balance, unassigned net, and business total for each case. Include the ₹1,000/₹500/₹200 example and a case with no configured bank account. The tests must prove that cash and noncash shadow rows are never counted twice.

### 2. Introduce one typed balance projection

Extract the cash, named-bank, and unassigned calculations from Day Book into a bounded finance projection service. Keep existing database rows and posting transactions intact initially. Give dashboard, Day Book, stock funding, and finance summaries the same projection. Name the unassigned bucket explicitly in the UI and exports; avoid presenting it as a particular bank account.

### 3. Complete the unassigned register and reconciliation

Add searchable, dated unassigned noncash movements with source reference, payment mode, status, and a reasoned correction path. Named Bank Book remains account-specific. Show the equation between its totals, Cash Book, unassigned net, and the combined business total. Any optional later assignment to a named account must be explicit, audited, and must not duplicate or change the original business event.

### 4. Make failures visible and writes auditable

Replace zero/empty fallbacks on failed expense reads with error states and retry. Return specific save/void failure reasons, including a closed day. Preserve immutable history and source references. Audit manual bank primary-account changes only if that function is retained.

### 5. Reconcile legacy data on a copy

Use a SQLite-consistent copy, check integrity and current schema, and report unmatched, duplicate-looking, unassigned, and ambiguous movements by source. Verify opening balances and compare Day Book, Cash Book, named accounts, and unassigned net. Never infer an old bank account or payment mode without source evidence. Any correction needs a reversible backup and an audit entry.

### 6. Precision, scale, and release gates

After the balance rules are stable, migrate financial values to exact paise/decimal representation in a separate versioned migration with before/after checks. Replace whole-ledger reads with indexed aggregation or paging, then benchmark large periods. Run targeted and full tests, static analysis, migration-on-copy, Windows release build, update rehearsal, and manual business-day walkthrough.

## Definition of done for this module

- Every source flow in the matrix posts exactly once, and void/reversal preserves traceability.
- For any selected date or period, **business total = cash + named banks + unassigned noncash** to the paise; UI and exports disclose all components.
- Expense, Bank Book, Cash Book, Day Book, dashboard, and stock-funding availability agree with the contract; no hidden bank-account requirement is introduced.
- A database read failure cannot display zero as though it were a valid balance; a closed-day write gives a clear rejection.
- Historical discrepancies are listed and reviewed on a copy; no automatic assignment or fabricated balance is used.
- Tests cover normal, empty, failure, historical, and boundary cases; performance and migration gates pass on realistic data.

## Out of scope for this first module

Cloud restore, email OTP, physical stock certification, and the UI redesign of unrelated modules remain separate completion tracks. Their completion is required for the whole product, but not for closing this finance module.
