# Phase 3 query performance

## Reproducing the measurement

Run `flutter test --no-pub -r expanded tool/phase_three_benchmark_test.dart`
from the project root. The test creates an in-memory SQLite database with
10,000 customers, 10,000 active suppliers, 3,000 invoices, 50,000 available
gold units and 50,000 linked purchase HUID records. No shop data is required.
Each operation runs once to warm up and five more times for the median.

| Repository operation | Before (ms) | After (ms) |
| --- | ---: | ---: |
| Count customers added today | 179.435 | 0.682 |
| Open customer directory | 421.662 | 28.158 |
| Open supplier directory | 123.140 | 1.375 |
| Exact scan of the oldest HUID | 46.686 | 0.568 |
| Suggestions for the same HUID | 71.844 | 29.432 |

The baseline timed `getAllCustomers()` and `getAllSuppliers()`. The updated
directory measurements include the whole-directory totals and the first
40 cards. The supplier query checks one extra row for the next page.
These numbers describe warm repository calls on one development computer.
Screen rendering, cold startup, disk latency, other inventory distributions
and the cost of scrolling through every page are outside the measurement.

## Behavior to preserve

- Customer search, category and activity filters apply before paging. Stats
  cover the full directory. Equal sort keys use the numeric customer ID.
  Opening the list leaves stored customer tiers untouched.
- Supplier pages use the last business name and ID as a cursor. Active
  suppliers can be found by contact name, business name, GST number or mobile.
- Both directories prefetch on scroll. A manual button remains available
  for keyboard navigation and to retry a failed page.
- Exact scans use indexed HUID, unit code and purchase links. Suggestions
  rank eligible parents before fetching their sibling pieces. Sold units
  and other metals must stay out of the result.
- Dashboard counts use local midnight boundaries. Order and collection
  alerts retain overdue records. Girvi's domain policy still evaluates
  calendar-month and maturity edge cases.

## Remaining costs

Substring searches may scan many identifiers. Stats cover the entire
directory and scoring still depends on transaction history. High-volume
shops with many repeat visits should also profile their own database copy.
The indexes are additive and created on database open. No installer build
or version change belongs to this phase.
