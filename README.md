# Egypt Discover

Discover the Timeless Magic of Egypt. Flutter app (Android), Arabic RTL + English (+ 6 UI languages), free data sources only.

- 130 places in all 27 governorates (Wikipedia, CC BY-SA, retrieved 2026-11-27), 33 food/history entries. Regenerate with `tools/fetch2.py`.
- Map: OpenStreetMap. Nearby services: Overpass API. Weather: Open-Meteo. Currency: open.er-api.com.
- On-device guide (database search, not generative AI).
- No accounts, no backend, no paid services. See "What works, what does not" inside the app for limits.

Build: `flutter pub get && flutter build apk --release` (CI does this on every `v*` tag).
