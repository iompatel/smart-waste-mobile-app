# Smart Waste Mobile (Flutter)

Flutter (Dart) mobile app version of the Smart Waste web portal.

## Platforms

- Android
- iOS
- Web (optional)

## Screens (Widget-based UI)

- Auth: Login, Signup, Forgot Password
- Dashboard: summary cards
- Tickets: list + create/edit/complete + photo attachment
- Hire Worker: create/assign/complete requests
- Notifications: list + mark read / mark all read
- Profile: view + update
- Settings: theme mode
- Admin: users/workers management, broadcast desk, activity log

## Backend + Database Connectivity

The app connects to the existing SmartWasteWebPortal REST API (`backend/src/server.js`), which persists data to MongoDB.

## Live Connectivity (Web + App)

The web portal and mobile app are connected to the same backend API.

- Web portal: https://smartwasteportal.onrender.com
- Backend API: https://smartwaste-backend-5zei.onrender.com/api

Default API base URL:

- Android emulator: `http://10.0.2.2:4000/api`
- Other platforms: `http://localhost:4000/api`

Override the base URL:

`flutter run --dart-define=API_BASE_URL=http://<host>:4000/api`

## Run (Local)

1. Start the backend:
   - `cd /Users/ompatel/Desktop/SmartWasteWebPortal/backend`
   - `npm install`
   - `npm run dev` (or `npm start`)
2. Run the Flutter app:
   - `cd /Users/ompatel/Desktop/App/smart_waste_mobile`
   - `flutter pub get`
   - `flutter run`

## Notes

- Android: `android:usesCleartextTraffic="true"` is enabled for local HTTP dev.
- iOS: ATS is relaxed in `ios/Runner/Info.plist` for local HTTP dev and includes photo/camera usage descriptions.

## Release APK

- `releases/SmartWasteApp-release.apk`
