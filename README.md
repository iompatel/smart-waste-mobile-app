<div align="center">
  <img src="./assets/hero.svg" alt="SmartWaste Mobile — Flutter app for citizens, workers and admins" width="100%">
</div>

<p align="center">
  <img alt="Flutter" src="https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white">
  <img alt="Dart" src="https://img.shields.io/badge/Dart-3.11-0175C2?style=for-the-badge&logo=dart&logoColor=white">
  <img alt="Platforms" src="https://img.shields.io/badge/Android%20%C2%B7%20iOS%20%C2%B7%20Web-3DDC84?style=for-the-badge&logo=android&logoColor=white">
  <img alt="Release" src="https://img.shields.io/badge/APK-GitHub%20Releases-45BA50?style=for-the-badge&logo=android&logoColor=white">
</p>

<p align="center">
  <sub>Flutter · go_router · Provider · Firebase Auth · Google Sign-In · Photon Geocoding · Live GPS · Calm Civic Utility UI</sub>
</p>

<p align="center">
  <b>SmartWaste in your pocket — fully synchronized with SmartWasteWebPortal.</b><br>
  <sub>Report waste with live address autocomplete and scheduled slots, track collectors with 3-second GPS & 500m proximity alerts, verify handovers with 6-digit OTP + after-photo proof, and manage city fleet operations cleanly on mobile.</sub>
</p>

---

## 📱 Features by Role

### Citizens
- **Auth & Verified Onboarding:** Firebase Email/Password + Google Sign-In bridge, 3-step verified citizen signup (`/api/auth/signup` + verification polling + `/api/auth/complete-signup`), and Firebase password reset.
- **Calm Civic Overview:** Interactive resolution `ScoreRing`, live active pickup spotlight card, private OTP quick preview, and quick actions.
- **Waste Reporting & Live Tracking:** Category & SLA priority chips (`High 2h` / `Medium 8h` / `Low 24h`), Photon OSM address autocomplete (`/api/locations/search`) + device GPS pin, scheduled date & slot selector, compressed evidence photo capture, 3-second live worker route tracking with 500m nearby banner, `tel:` worker call, in-ticket real-time chat, and post-completion 1–5 star ratings.
- **Hire Dedicated Crew:** Personal cleanup bookings with scheduled dates/slots, worker assignment status, and one-tap call.
- **Preferences:** Light, Dark, and System themes, notification controls, and Help/SLA FAQ & Terms.

### Field Workers
- **Operative Console Login:** Sign in using numeric Worker ID or work email (`/api/auth/worker-login`).
- **Field Cockpit:** Live On-Duty / Off-Duty switch (`/api/workers/me/availability`), 20-second heartbeat pings, and automatic 10-second Android GPS telemetry (`/api/workers/me/location`).
- **Route Queue & Verified Handover:** Step-by-step progression (`Accept` → `Start Collection` → `Complete`), 6-digit resident OTP verification + mandatory after-cleanup photo, categorized cancellation query sheet, one-tap resident call & Google Maps navigation.
- **My Leaves:** Submit Personal, Sick, Casual, Emergency, or Annual leave requests and inspect approval/rejection notes.

### Admins
- **Protected Admin Gateway:** Connects cleanly to `https://admin.smartwaste.dpdns.org/api` with session cookies, `X-Admin-CSRF`, and optional Cloudflare Basic Auth gateway credentials.
- **Command Center & Live Fleet Map:** Live online worker counter, 7-day ticket volume chart, pending ticket dispatch assignment, and 5-second polling fleet GPS map (`/api/admin/worker-locations`).
- **Workforce, Audit & PDFs:** Approve/reject worker leaves (`/api/admin/leaves*`), manage citizens & workers with skills, download Corporation PDF Registers (`/api/admin/reports/:role`) directly into Android Downloads, send audience-targeted broadcasts, and inspect paginated audit logs (`/api/activity`).

---

## 🔌 Backend Configuration

By default, the app connects to the production [SmartWasteWebPortal](https://github.com/iompatel/smartwaste-portal) services:

| Surface | Default URL |
| :--- | :--- |
| Public & Worker API | `https://smartwaste-backend-5zei.onrender.com/api` |
| Private Admin API | `https://admin.smartwaste.dpdns.org/api` |
| Render Wake Probe | `/ready` (`https://smartwaste-admin-backend.onrender.com/api/ready` for Admin) |

Override endpoints at build time (release builds are HTTPS-only):

```bash
flutter run --dart-define=API_BASE_URL=https://your-api.example.com/api
```

Use `--dart-define=ADMIN_API_BASE_URL=https://admin.example.com/api` when the admin API is hosted separately.

---

## 📦 Build & Releases

- Automated verified builds run via [build-apk.yml](.github/workflows/build-apk.yml) (`flutter analyze`, `flutter test`, and `flutter build apk --release`) and publish `SmartWaste-Citizen-release.apk`, `SmartWaste-Worker-release.apk`, and `SmartWaste-Admin-release.apk` under **GitHub Releases (`apk-latest`)** and Workflow Artifacts.
- Local build:

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release --flavor citizen -t lib/main_citizen.dart
flutter build apk --release --flavor worker -t lib/main_worker.dart
flutter build apk --release --flavor admin -t lib/main_admin.dart
```

## 📄 License

MIT — see [LICENSE](./LICENSE).
