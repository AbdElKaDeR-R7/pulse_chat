# PulseChat — Real-Time Flutter Chat App (Web & Mobile)

Built for **Alexandria National University — Faculty of Computer and Information (Mobile Programming: Flutter & Dart)**.

PulseChat is a modular, responsive Flutter application designed to run seamlessly in **VS Code on Google Chrome (Web)** as well as **Android**. It implements:

- **Modular Architecture**: Clean separation across `lib/models/`, `lib/services/`, `lib/providers/`, `lib/screens/`, and `lib/widgets/`.
- **State Management**: `Provider` (`ChangeNotifier`) across auth, chat rooms/messages, external API discovery, and light/dark theme.
- **Firebase Integration**: `firebase_auth` (Email/Password sign-in & sign-up), `cloud_firestore` (real-time chat rooms, messages, read receipts), and `firebase_storage` (web- & mobile-safe image upload via `Uint8List` / `putData`).
- **Live External APIs (`http`)**:
  - **Quotes / Icebreakers API**: `https://dummyjson.com/quotes` (browse, search, and send directly into any chat room).
  - **Dictionary API**: `https://api.dictionaryapi.dev/api/v2/entries/en/<word>` (live word lookup inside the app with phonetic + definitions).
  - Includes strongly typed Dart `fromJson` models plus graceful **Loading**, **Empty**, **Timeout**, and **Offline/HTTP Error** handling with a **Retry** button.
- **Responsive Design**: Adaptive layout using `LayoutBuilder` — NavigationRail + split master-detail view on wide Chrome windows, bottom NavigationBar + pushed chat screen on mobile screens.
- **Strict Security Rules**: Sample custom rules included in `firestore.rules`.
- **Instant Chrome Demo Mode**: If Firebase keys are not configured yet, PulseChat launches cleanly in VS Code Chrome with a working **Try Demo Mode** button so you can test every screen and live API immediately, then switch to live Firebase once you run `flutterfire configure`.

---

## Quick Start in VS Code (Chrome Web)

1. **Extract & open** the `pulse_chat` folder in **VS Code**.
2. **Generate platform scaffolding** (only needed once if `android/`/`web/` files need refreshing):
   ```bash
   flutter create . --platforms=web,android
   ```
3. **Install dependencies**:
   ```bash
   flutter pub get
   ```
4. **Run on Google Chrome**:
   ```bash
   flutter run -d chrome
   ```
   Or press **F5** in VS Code after selecting **Chrome (web-javascript)** in the bottom-right device picker.

---

## Connecting Your Own Firebase Project (Mandatory for Submission)

1. Create a project in the [Firebase Console](https://console.firebase.google.com/).
2. Enable:
   - **Authentication** → Sign-in method → **Email/Password**
   - **Cloud Firestore** → Create database (deploy rules from `firestore.rules`)
   - **Firebase Storage** → Enable default bucket
3. Install & run FlutterFire CLI in the project root:
   ```bash
   dart pub global activate flutterfire_cli
   flutterfire configure
   ```
   This replaces `lib/firebase_options.dart` with your real keys and enables live Firebase Auth, Firestore, and Storage automatically.
4. Keep `google-services.json`, `GoogleService-Info.plist`, and any private keys out of your public GitHub repo (`.gitignore` already excludes them).

---

## Folder Structure

```text
pulse_chat/
├── lib/
│   ├── main.dart
│   ├── firebase_options.dart
│   ├── models/
│   │   ├── user_model.dart
│   │   ├── chat_room_model.dart
│   │   ├── message_model.dart
│   │   ├── quote_model.dart
│   │   └── dictionary_entry_model.dart
│   ├── services/
│   │   ├── auth_service.dart
│   │   ├── firestore_chat_service.dart
│   │   └── external_api_service.dart
│   ├── providers/
│   │   ├── auth_provider.dart
│   │   ├── chat_provider.dart
│   │   ├── discover_provider.dart
│   │   └── theme_provider.dart
│   ├── screens/
│   │   ├── auth_screen.dart
│   │   ├── home_shell_screen.dart
│   │   ├── chats_list_screen.dart
│   │   ├── chat_room_screen.dart
│   │   ├── discover_screen.dart
│   │   └── profile_screen.dart
│   └── widgets/
│       ├── chat_tile.dart
│       ├── message_bubble.dart
│       ├── loading_state_widget.dart
│       ├── empty_state_widget.dart
│       ├── error_retry_widget.dart
│       └── responsive_layout.dart
├── web/
│   ├── index.html
│   └── manifest.json
├── firestore.rules
├── pubspec.yaml
├── analysis_options.yaml
└── .gitignore
```

---

## Testing Checklist (for Technical Report & Demo)

- [ ] Sign up / Sign in with Firebase Auth (and test validation errors)
- [ ] Start a new 1-on-1 or group chat room and send real-time text messages
- [ ] Verify read receipts (`✓` sent / `✓✓` read)
- [ ] Upload and preview an image attachment via Firebase Storage
- [ ] Open **Discover** tab → fetch live quotes from DummyJSON API
- [ ] Search a word (e.g., `flutter`, `algorithm`) via Dictionary API
- [ ] Disable network / trigger invalid query → confirm Empty & Error + **Retry** action
- [ ] Resize Chrome window between mobile width (`< 800px`) and desktop width (`>= 800px`) → verify zero overflow errors
