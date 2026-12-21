# Lotus ERP

Lotus ERP is a Flutter-based jewellery billing and operations system for sales,
girvi, stock, customers, suppliers, finance, billing setup,
and reporting.

## Technology

- Flutter and Dart
- Drift with SQLite for local persistence
- Firebase email sign-in and online session checks with a local owner profile
- GoRouter for declarative navigation
- Riverpod scope, ChangeNotifier controllers and Drift streams

## Local Development

```bash
flutter pub get
flutter analyze
flutter test --no-pub --concurrency=4 --timeout=2m
flutter test --no-pub -r expanded tool/phase_three_benchmark_test.dart
```

## Windows Installation

See [installer/INSTALL.md](installer/INSTALL.md) for the Version 1 installer,
data location, backup procedure, and the update process.

## Engineering Standards

- Keep business rules out of widgets.
- Put database work behind repositories or dedicated data sources.
- Use transactions for billing, stock, payment, and ledger mutations.
- Prefer typed Drift queries over raw SQL unless raw SQL is clearly justified.
- Add regression tests for every financial calculation, migration, and posting flow.
- Keep screens focused and split large operational workflows into reusable sections.

## Workspace and release checks

From the dashboard, use Ctrl+K or Command+K to find workspaces, settings,
customers, suppliers, invoices and Girvi tickets. Use the search menu to narrow
the scope. Arrow keys select a result and Enter opens it.

See [the project review](docs/audits/project-review-1.0.24.md) for the module
map, Day Book reconciliation rules, performance measurements and release checks.
Use the [Windows build procedure](installer/INSTALL.md) to include account
recovery and backup configuration when packaging a release.
