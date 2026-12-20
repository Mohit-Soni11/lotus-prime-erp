# Phase 5 workspace design system

## Shared components

| Responsibility | Entry point |
| --- | --- |
| Semantic colors, text hierarchy, spacing, width limits and motion | `lib/theme/lotus_tokens.dart` |
| Flutter themes for workspace and light document surfaces | `lib/theme/lotus_theme.dart` |
| Desktop sidebar and compact drawer | `lib/ui/layout/app_shell.dart`, `lib/ui/layout/sidebar/custom_sidebar.dart` |
| Back action, title, actions, loading and availability | `lib/ui/shared/lotus_module_app_bar.dart`, `lib/ui/shared/system_status_badge.dart` |
| Dashboard composition and card sizing | `lib/ui/dashboard/dashboard_layout.dart`, `lib/ui/dashboard/dashboard_metric.dart` |
| Dashboard data dependencies | `lib/logic/dashboard/dashboard_sources.dart` |
| Search dialog and record lookups | `lib/ui/dashboard/workspace_search.dart`, `lib/logic/dashboard/dashboard_repository.dart` |
| Settings groups and search | `lib/ui/settings/settings_dashboard/settings_screen.dart` |

Use the existing module color classes for feature-specific styling. Their common colors now come from the shared palette. Document text uses dark ink on light backgrounds. The dashboard keeps navy navigation and uses dark text on warm white panels. Its four tinted summary cards share the left column with rates, daily activity and Cash & Bank. Shop identity, quick actions and payment status share the right column. Narrow windows use fewer cards per row. Dashboard colors live in `lib/theme/dashboard/dashboard_palette.dart`. Gold marks navigation and primary actions. Preserve the context-specific colors for metals, payment modes and printed documents. The desktop theme requests Segoe UI and supplies fallback families for other platforms and scripts.

## Interaction and layout

- The shell switches to a drawer below 900 logical pixels. The desktop rail keeps group menus available after collapse. The dashboard measures its own remaining space after navigation and padding.
- Press Ctrl+K or Command+K on the dashboard to open search. Use the arrow keys to move, Enter to open and Escape to dismiss. An empty query lists destinations from the workspace menu and Settings. Record lookups wait 220 ms after typing and ignore results from superseded requests.
- Customer matches use the profile route. Invoice matches pass the original number and month to Invoice Center. Girvi matches use the current ticket table and account route. Selecting a record does not edit it.
- Settings filters on name, description and category. Clear the field or use Show all settings to reset.
- Use `LotusLayout.transition` and `LotusAnimatedSize` for new motion that respects the system animation preference. The shared dashboard and invoice clock schedules the next minute boundary.

## Verification

Run `dart analyze` and `flutter test --no-pub --concurrency=4 --timeout=2m` from the project root. The focused checks in `test/workspace_design_test.dart` and `test/workspace_search_test.dart` use Flutter widgets and an isolated in-memory database. They cover the dashboard at widths from 320 to 1920 logical pixels, larger text, reduced motion, drawer and sidebar actions, settings filters, keyboard selection, stale results, retry, invoice dates and current Girvi tickets.

For a Windows release, also check scaling and keyboard traversal on the intended shop display. The widget checks do not exercise an installed executable, printer hardware or a production shop database. Phase 5 leaves the schema, installer and application version unchanged.
