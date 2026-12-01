<div align="center">
  <img src="./assets/hero.svg" alt="SmartWaste Mobile — Flutter app for citizens, workers and admins" width="100%">
</div>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white">
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.11-0175C2?style=for-the-badge&logo=dart&logoColor=white">
  <img alt="Platforms" src="https://img.shields.io/badge/Android%20%C2%B7%20iOS%20%C2%B7%20Web-3DDC84?style=for-the-badge&logo=android&logoColor=white">
  <img alt="Release" src="https://img.shields.io/badge/APK-in%20releases-8b5cf6?style=for-the-badge&logo=android&logoColor=white">
</p>

<p align="center">
  <sub>Flutter · go_router · Provider · Firebase Auth · Google Sign-In · sqflite · image_picker</sub>
</p>

<p align="center">
  <b>SmartWaste in your pocket.</b><br>
  <sub>The field companion to the SmartWaste portal: report a bin, attach a photo, follow the collector, complete a pickup with proof, and manage accounts — against the same REST API as the web app.</sub>
</p>

<div align="center">
  <img src="./assets/divider.svg" alt="" width="100%">
</div>

## 📖 Contents

- [Screens](#-screens)
- [Architecture](#-architecture)
- [Quick start](#-quick-start)
- [Connecting a backend](#-connecting-a-backend)
- [Firebase auth](#-firebase-auth)
- [Project structure](#-project-structure)
- [Build a release](#-build-a-release)
- [Security notes](#-security-notes)
- [Limitations](#-limitations)
- [License](#-license)

<div align="center">
  <img src="./assets/divider.svg" alt="" width="100%">
</div>

## 📱 Screens

<table>
  <tr>
    <td valign="top" width="50%">

**Citizen**
- Splash, login, signup, forgot password
- Dashboard summary cards
- Ticket list, create, edit and complete
- Photo attachment from camera or gallery
- Hire a worker
- Notifications with mark-read
- Profile and settings

    </td>
    <td valign="top" width="50%">

**Worker**
- Assigned ticket queue
- Status progression through the lifecycle
- Completion with after-photo proof
- Availability state
- Ticket-scoped notifications

    </td>
  </tr>
  <tr>
    <td valign="top">

**Admin**
- User management (list, create, detail)
- Worker management (list, create, detail)
- Broadcast desk
- Activity log

    </td>
    <td valign="top">

**Shell**
- Role-aware routing with redirects
- Light / dark / system theme
- Session persistence across restarts
- Pull-to-refresh lists
- Empty, loading and error states

    </td>
  </tr>
</table>

<div align="center">
  <img src="./assets/divider.svg" alt="" width="100%">
</div>

## 🏗️ Architecture

```mermaid
flowchart TD
    A[main.dart] --> R[go_router<br/>auth-gated routes]
    R --> P[Provider scope<br/>session + theme]
    P --> F[Feature screens]
    F --> S[services/<br/>api_client · auth_api · portal_api]
    S -->|HTTP| API[SmartWaste REST API]
    S --> L[(sqflite<br/>local cache)]
    F --> SP[(shared_preferences<br/>token + prefs)]
    F --> FB[Firebase Auth<br/>+ Google Sign-In]
    F --> IP[image_picker]
```

`ApiClient` centralises base URL, headers, JSON decoding, timeouts and error mapping, so feature screens never build a request by hand. `ApiException` gives every failure a typed shape the UI can render.

<div align="center">
  <img src="./assets/divider.svg" alt="" width="100%">
</div>

## 🚀 Quick start

Requires the Flutter SDK with Dart 3.11+.

```bash
flutter pub get
flutter run
```

A prebuilt Android APK is committed at `releases/SmartWasteApp-release.apk` if you just want to try it.

<div align="center">
  <img src="./assets/divider.svg" alt="" width="100%">
</div>

## 🔌 Connecting a backend

The app defaults to the local development API:

| Target | Default base URL |
|:--|:--|
| Android emulator | `http://10.0.2.2:4000/api` |
| iOS simulator / desktop / web | `http://localhost:4000/api` |

Override it at build time — nothing is hardcoded:

```bash
flutter run --dart-define=API_BASE_URL=https://your-api.example.com/api
```

`USE_LOCAL_BACKEND=true` switches to the local backend profile for web builds.

<div align="center">
  <img src="./assets/divider.svg" alt="" width="100%">
</div>

## 🔥 Firebase auth

The app supports email/password and Google sign-in through Firebase. Add your own `google-services.json` (Android) and `GoogleService-Info.plist` (iOS) from the Firebase console, and enable the providers you intend to use.

> [!IMPORTANT]
> Those files are environment-specific and are not included. Never commit real Firebase config if your project treats it as private; load it through your build pipeline instead.

<div align="center">
  <img src="./assets/divider.svg" alt="" width="100%">
</div>

## 🗂️ Project structure

```text
lib/
├── main.dart
├── app/
│   ├── app_router.dart        # go_router with auth guards
│   └── app.dart               # MaterialApp, theme, providers
├── core/
│   ├── config.dart            # API base URL and local-backend switch
│   └── theme/                 # light, dark and system themes
├── models/                    # Ticket, User, Worker, Notification
├── services/
│   ├── api_client.dart        # HTTP, headers, decoding, errors
│   ├── api_exception.dart     # Typed failures
│   ├── auth_api.dart          # Login, signup, session
│   ├── portal_api.dart        # Tickets, hires, admin, notifications
│   └── local/                 # sqflite cache and secure storage
└── features/
    ├── splash/  auth/  dashboard/  tickets/
    ├── hire/    notifications/  profile/  settings/
    └── admin/
android/  ios/  web/           # Platform runners
releases/                      # Prebuilt Android APK
test/                          # Widget tests
```

<div align="center">
  <img src="./assets/divider.svg" alt="" width="100%">
</div>

## 📦 Build a release

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://your-api.example.com/api
flutter build ios --release --dart-define=API_BASE_URL=https://your-api.example.com/api
flutter build web --release --dart-define=API_BASE_URL=https://your-api.example.com/api
```

Android release signing uses your own keystore — configure `android/key.properties` and never commit it.

<div align="center">
  <img src="./assets/divider.svg" alt="" width="100%">
</div>

## 🔐 Security notes

- Tokens persist through `shared_preferences`; on a shared device, sign out explicitly.
- All authorisation is enforced by the backend. Hiding an admin route in the router is convenience, not protection.
- Photo uploads stay scoped to the signed-in user's tickets.
- No API keys or service-account files are stored in this repository.
- TLS is required for any non-local `API_BASE_URL`.

<div align="center">
  <img src="./assets/divider.svg" alt="" width="100%">
</div>

## ⚠️ Limitations

- **The APK is a development artifact.** It is signed for testing, not for store distribution.
- **Push notifications are not wired.** The notification screen reads from the API; there is no FCM delivery path yet.
- **Offline is cache-only.** `sqflite` keeps the last known state; writes still require a reachable API.
- **One backend contract.** The app targets the Express/Mongo API in `smartwaste-portal`; changes there must be mirrored in `portal_api.dart`.
- **No integration tests.** `test/widget_test.dart` is a smoke test; the portal and backend remain the tested surfaces.

## 📄 License

MIT — see [LICENSE](./LICENSE).

The APK in `releases/` is distributed under the same terms. Firebase, Google Sign-In and the Flutter SDK keep their own licenses.

<br>

<div align="center">
  <img src="./assets/divider.svg" alt="" width="100%">
  <sub>Web portal: <a href="https://github.com/iompatel/smartwaste-portal">smartwaste-portal</a> · API client shared by both clients.</sub>
</div>
