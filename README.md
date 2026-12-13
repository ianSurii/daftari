<p align="center">
  <img src="android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" width="96" alt="Daftari icon">
</p>

<h1 align="center">Daftari</h1>

<p align="center">
  Know exactly how much came in — in the last 30 minutes, since you opened shop, or ever.<br>
  <sub>Works with M-Pesa today. Paybill is coming next.</sub>
</p>

<p align="center">
  <a href="https://github.com/ianSurii/daftari/actions/workflows/release.yml"><img src="https://github.com/ianSurii/daftari/actions/workflows/release.yml/badge.svg" alt="Android release"></a>
  <a href="https://github.com/ianSurii/daftari/releases/latest"><img src="https://img.shields.io/github/v/release/ianSurii/daftari?label=release&color=1c1c1e" alt="Latest release"></a>
  <img src="https://img.shields.io/badge/Flutter-3.50-02569B?logo=flutter&logoColor=white" alt="Flutter 3.50">
  <img src="https://img.shields.io/badge/Dart-3.12-0175C2?logo=dart&logoColor=white" alt="Dart 3.12">
  <img src="https://img.shields.io/badge/Android-7.0%2B-34A853?logo=android&logoColor=white" alt="Android 7.0+">
  <img src="https://img.shields.io/badge/state-GetX-8A2BE2" alt="GetX">
  <img src="https://img.shields.io/badge/storage-Hive-F6A623" alt="Hive">
  <img src="https://img.shields.io/badge/data-on%20device-2E7D32" alt="Data stays on device">
  <a href="https://iansurii.github.io/daftari/privacy/"><img src="https://img.shields.io/badge/privacy-policy-1c1c1e" alt="Privacy policy"></a>
</p>

## Screenshots

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/dashboard.png" width="200" alt="Dashboard"><br><sub>Totals for any period</sub></td>
    <td align="center"><img src="docs/screenshots/recording.png" width="200" alt="Recording a session"><br><sub>Recording from now</sub></td>
    <td align="center"><img src="docs/screenshots/notification.png" width="200" alt="Live notification"><br><sub>Live stats notification</sub></td>
    <td align="center"><img src="docs/screenshots/end-session.png" width="200" alt="Ending a session"><br><sub>Name and end a session</sub></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/sessions.png" width="200" alt="Sessions"><br><sub>Search and filter sessions</sub></td>
    <td align="center"><img src="docs/screenshots/session-details.png" width="200" alt="Session details"><br><sub>Session breakdown</sub></td>
    <td align="center"><img src="docs/screenshots/receipt.png" width="200" alt="Receipt"><br><sub>Every receipt, parsed</sub></td>
    <td></td>
  </tr>
</table>

## What it does

- **Captures payments as they arrive.** Daftari reads payment confirmations from your notifications (M-Pesa for now), so it never needs SMS permission.
- **Answers "how much?" for any window.** 30 min, 1 hour, 6 hours, 24 hours, today, this week, a custom range or all time — with total, count, average and largest payment.
- **Records sessions.** Tap **From now** when you open shop; everything received until you end it belongs to that session. Tapping any other period asks before ending it, so a stray tap never resets your count.
- **Keeps working in the background.** Payments are captured with the app closed, and a silent notification keeps the running total up to date.
- **Counts each transaction once.** Receipts are matched by their transaction code, so a re-sent message is never counted twice.
- **Lets you tidy up.** Swipe a payment to check it or remove it from totals, paste a receipt from the clipboard, and browse, search, rename or delete past sessions.

Everything is stored on the phone with Hive. Nothing is uploaded.

## Getting started

```bash
flutter pub get
flutter run
```

On first launch, allow **Notification access** for Daftari so it can see payment confirmations, and allow notifications for the live total.

Run the checks:

```bash
flutter analyze
flutter test
```

## Project structure

Built with [GetX](https://pub.dev/packages/get) — pages are generated with `get create page:<name>`.

```
lib/app/
├── core/       theme, formatting and shared widgets
├── data/       models, M-Pesa parser, Hive repositories, platform services
├── modules/    one folder per page: bindings, controllers, views, widgets
└── routes/     app_pages.dart and app_routes.dart
```

The notification listener lives in `android/app/src/main/kotlin/com/erevu/daftari/`.

## Releases

Pushing a `v*` tag runs [`.github/workflows/release.yml`](.github/workflows/release.yml), which tests, builds a signed APK and App Bundle, and attaches both to a GitHub release.

```bash
git tag v1.0.0 && git push --tags
```

The workflow needs these repository secrets: `ANDROID_KEYSTORE_BASE64`, `ANDROID_KEYSTORE_PASSWORD`, `ANDROID_KEY_ALIAS` and `ANDROID_KEY_PASSWORD`. For local release builds, put the same values in `android/key.properties` (git-ignored).

## Privacy

Daftari keeps everything on the phone and has no internet permission in release builds. Read the full [privacy policy](https://iansurii.github.io/daftari/privacy/). The website lives in [`site/`](site/) and deploys to GitHub Pages through [`.github/workflows/pages.yml`](.github/workflows/pages.yml).

---

<sub>Daftari is not affiliated with Safaricom and does not verify payments. Always confirm in your official M-Pesa account.</sub>
