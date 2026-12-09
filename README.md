# Kharcha Paani Admin Portal

Flutter Web portal for auditing household groups, users, and expenses. Admin sign-in uses Firebase Authentication. The portal reads records from Cloud Firestore.

## Run locally

Use Flutter 3.50.1 stable with Dart 3.14.0. Copy `.env.example` to `.env.local` and fill in your Firebase web app configuration. Admins use an existing Firebase Email/Password account with the boolean `admin: true` custom claim.

```sh
flutter pub get --enforce-lockfile
flutter run -d chrome --dart-define-from-file=.env.local
```

Enter your account password in the sign-in form. Keep local configuration, account credentials, and service account keys outside version control.

## Build and verify

```sh
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
flutter build web --release --web-content-hash --dart-define-from-file=.env.local
```

The release is generated in `build/web`. The Firebase Hosting configuration provides direct URL routing and cache headers for versioned assets.

## Browser tests

Use Node 24, a supported JDK, and the Firebase CLI. The browser tests seed synthetic records in the local Firebase emulators and generate credentials for those test accounts on each run.

```sh
flutter build web --debug --no-web-resources-cdn --dart-define=FIREBASE_EMULATORS=true --output=.dart_tool/emulator-web
npm ci --prefix tool
npx --prefix tool playwright-core install chromium
firebase emulators:exec --only auth,firestore --project demo-kharcha-paani --config firebase.emulators.json "npm --prefix tool test"
```

Set `PLAYWRIGHT_CHROMIUM_EXECUTABLE` to use an existing Chrome or Chromium installation. GitHub Actions runs formatting, analysis, Flutter tests, the release build, and the emulator suite. See [Architecture](ARCHITECTURE.md) for the project structure.
