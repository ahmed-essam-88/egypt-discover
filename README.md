# Egypt Discover

Free, open Flutter travel app for Egypt (Arabic / English). Build: `flutter build apk --release`; tagged pushes build and attach an APK via GitHub Actions.

Works: 128 places in all 27 governorates (Wikipedia, CC BY-SA), search, OpenStreetMap map and nearby services, trip planner, on-device guide (database search, not generative AI), food, culture and quiz, passport stamps, traveler dashboard (Open-Meteo, open.er-api), emergency numbers, camera labels / Latin OCR / translator (ML Kit, on device), free Firebase accounts, community posts, provider listings with admin review, announcements, owner-only admin screen.

Not available (no free option or not built): in-app booking, payments, flights, generative AI chat, opening hours and prices (no verified free source), marketplace, AR/VR/3D, offline map tiles. Not tested on a real phone.

Firebase: project egypt-discover-6b2db (Spark). The web API key in `lib/cloud.dart` is a public client identifier; access is enforced by `firebase/firestore.rules`.
