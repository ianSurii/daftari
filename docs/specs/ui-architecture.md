# Daftari UI architecture

- Keep every page view short: compose widgets instead of embedding long UI trees.
- Place focused, reusable components outside page views.
- Put cross-page components in `lib/app/core/widgets`; keep page-specific components in the module's `widgets` directory.
- Use GetX modules with separate views, bindings, and controllers. Scaffold pages with the GetX CLI.
- Keep parsing, persistence, analytics, and platform integration outside views and widgets.
- Use a restrained, accessible, Apple-HIG-inspired visual style: clear typography, generous spacing, calm surfaces, and purposeful color.
- Import Material widgets through `lib/app/core/material.dart`. GetX 4 still requires Flutter's legacy Material types; the newer `material_ui` types are not compatible with its app theme.
- Build every page on `LargeTitlePage`, so the large title (with an optional subtitle below it) collapses into a compact bar on scroll.
- Take colors from the `AppColors` theme extension (neutral, iOS-style system grays). Reserve green for money received; avoid seed-generated tints and gradients.
- Group related rows in `GroupedSection` (inset, rounded, hairline separators) instead of free-floating cards.
- Payments count immediately. Swipe left to exclude a receipt from totals and collapse it into a retained "Removed" row; swipe right to check or restore it. Persist these states in Hive and retain receipt IDs to prevent duplicate imports.
- The selected period is the tracked period: save it natively on every change so the background listener totals that window (e.g. "Since 8:15 PM", "Last 30 min") while the app is closed, and restore it on launch. Non-payment M-Pesa alerts are ignored silently.
- "From now" starts a session stored in Hive. While it runs, the chip reads "Since 8:31 PM" with a live dot, and tapping it again only re-selects it; it never moves the start. A session ends only through "End session" and a confirmation dialog, where the user may name it (unnamed sessions are labelled by their time range). Ended sessions count payments by capture time, stay listed on the Sessions page, and can be selected to show their totals.
