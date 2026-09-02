# Padmavati Bangles — Flutter App

Contact management mobile app. Clean Architecture, feature-based folders, Riverpod, Material 3 (light theme), branded from the Padmavati Bangles logo.

## Requirements
- Flutter 3.35+ (developed on 3.41)
- The [backend](../backend) running and reachable

## Run
```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:4000/api
```

### API base URL per platform
| Target | URL |
|--------|-----|
| Android emulator | `http://10.0.2.2:4000/api` (default) |
| iOS simulator | `http://localhost:4000/api` |
| Physical device | `http://<your-computer-LAN-IP>:4000/api` |

Override at runtime with `--dart-define=API_BASE_URL=...` (see `core/constants/api_constants.dart`).

## Architecture
```
lib/
├── core/
│   ├── constants/   app + api constants
│   ├── theme/       app_colors (logo palette), app_typography, app_theme
│   ├── network/     dio_client, api_exception
│   ├── storage/     local_storage (SharedPreferences wrapper)
│   ├── utils/       validators, phone_utils, whatsapp_helper
│   └── providers/   app-level Riverpod providers (dio, repo, storage)
├── features/
│   ├── splash/      animated splash + routing
│   ├── passcode/    numeric keypad lock (verify / create)
│   ├── contacts/
│   │   ├── data/        remote data source + repository
│   │   └── presentation/ providers, screens (home, add/edit), widgets (card, whatsapp sheet)
│   └── settings/    passcode management + message templates
├── shared/
│   ├── widgets/     padmavati_logo, gradient_button, app_text_field, empty_state
│   └── models/      contact, app_settings
└── main.dart
```

## State management (Riverpod)
| Provider | Purpose |
|----------|---------|
| `contactsProvider` | `AsyncNotifier<List<Contact>>` — load + add/edit/delete |
| `searchQueryProvider` | live search text |
| `filteredContactsProvider` | instant client-side filtering across all fields |
| `selectionProvider` | multi-select set of contact ids |
| `settingsProvider` | local passcode + message templates |
| `localStorageProvider` | overridden in `main()` with the initialised instance |

## Key flows
- **App lock:** Splash reads `settingsProvider`; if passcode enabled → Passcode (verify) → Home, else → Home.
- **WhatsApp:** select contacts → "Send WhatsApp" → compose (templates) → opens `wa.me` chats sequentially (WhatsApp allows one chat per deep link); invalid numbers are skipped and reported. Android `<queries>` for `https`/`tel` are declared in the manifest.
- **Passcode:** 4-digit, stored locally via SharedPreferences; create flow asks to confirm.

## Branding
The lotus is drawn as a vector (`shared/widgets/padmavati_logo.dart`) and the wordmark uses the logo's multi-colour letters — so the app runs without any image asset. To use the real artwork, add `assets/images/logo.png` and swap `LotusMark` for `Image.asset(...)`.

## Verify
```bash
flutter analyze   # clean
flutter test      # smoke test: boot → splash → home
```
# padmavati_app
