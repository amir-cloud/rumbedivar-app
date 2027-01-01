# rumbedivar

روم به دیوار — Persian (RTL, `fa-IR`) WooCommerce shopping app for Android/iOS,
backed by the `rumbedivar/v1` WordPress plugin API
(sibling repo: `rumbedivar-wp-pluign`).

## Stack

Flutter 3.x / Dart 3.12 · Riverpod state · GoRouter navigation ·
server-driven config & landing content · encrypted local cart cache with WooCommerce session sync ·
JWT auth (password + SMS OTP) with one-shot refresh retry.

Production cart changes sync to the WooCommerce session through the WordPress
plugin, and scheduled-sale dates appear as a countdown on product details.
For Flutter web deployments, configure the plugin's allowed origins to include
the app origin so browser cart requests can send session cookies.

## Run

```bash
flutter pub get
flutter run                                            # prod API (default base URL in lib/config/api_config.dart)
flutter run --dart-define=WP_BASE_URL=https://staging.example.com
flutter run --dart-define=DEMO_MODE=true               # fully offline demo data/styles, no backend
```

Demo mode swaps every service for in-memory demo implementations
(`lib/demo/`) and loads appearance from bundled `assets/config.json`.
Set `appearance.home_background_color` and
`appearance.page_background_color` there to configure the demo home and
inside-page backgrounds; production reads the same keys from WordPress.

## Test / verify

```bash
flutter analyze
flutter test
flutter test --dart-define=DEMO_MODE=true test/screenshot_pages_test.dart --update-goldens  # page screenshots
powershell -File scripts/store_health_check.ps1    # nightly judge: analyze + tests + store files
```

## Layout

- `lib/config/` — API base URL, demo flag, bundled demo config
- `lib/core/` — ApiClient (Bearer + 401 refresh), AppError mapping, transitions, Persian date/shaping
- `lib/models/` — DTOs mirroring plugin `format_*` output (product, order, customer, landing, store config)
- `lib/services/` — one service per API area (auth, catalog, checkout, orders, blog, notifications, …)
- `lib/providers/` — Riverpod providers, cart/favorites/my-reviews state
- `lib/screens/` + `lib/widgets/` — pages and reusable widgets (incl. server-driven style variants)
- `lib/demo/` — offline demo services + data (paragraphs only via DEMO_MODE)
- `test/` — widget/unit tests; `test/real_services_test.dart` covers prod service parsing against a fake ApiClient

## Notes

- Single-locale app: UI strings are Persian, locale is locked to `fa-IR`.
- Cart state is cached in encrypted storage and synchronized to the
  WooCommerce session through the WordPress plugin; server prices and order
  totals remain authoritative at checkout.
- Store readiness (backup rules, privacy manifest, account deletion)
  is guarded by `scripts/store_health_check.ps1` — see `docs/store-health/LOOP.md`.
