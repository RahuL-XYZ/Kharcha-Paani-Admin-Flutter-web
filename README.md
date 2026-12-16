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

Set `PLAYWRIGHT_CHROMIUM_EXECUTABLE` to use an existing Chrome or Chromium installation. The suite covers login through the form, protected routes, navigation, pagination, and Firestore rules. See [Architecture](ARCHITECTURE.md) for the project structure.

## GitHub Actions and Firebase Hosting

Set up the `staging` and `production` GitHub environments with separate Firebase projects. Each project needs a registered Firebase web app, Email/Password authentication, Firestore, and the default Firebase Hosting site at `<project-id>.web.app`. Populate staging with synthetic data and give its smoke test account the boolean `admin: true` custom claim.

Set these variables separately in each GitHub environment.

| Variable | Value |
| --- | --- |
| `FIREBASE_DEPLOY_PROJECT_ID` | Firebase project ID used by the deploy command |
| `VITE_FIREBASE_API_KEY`, `VITE_FIREBASE_APP_ID`, `VITE_FIREBASE_AUTH_DOMAIN`, `VITE_FIREBASE_MESSAGING_SENDER_ID`, `VITE_FIREBASE_PROJECT_ID` | Values from that project's Firebase web app configuration. The two project IDs must match. |
| `VITE_FIREBASE_STORAGE_BUCKET` | Optional storage bucket from the web app configuration |
| `GCP_WORKLOAD_IDENTITY_PROVIDER` | Full Workload Identity Federation provider resource name |
| `GCP_DEPLOY_SERVICE_ACCOUNT` | Google Cloud service account email for that environment's Hosting deployment |

Set `STAGING_SMOKE_EMAIL` and `STAGING_SMOKE_PASSWORD` as secrets in the `staging` environment. The web app settings are compiled into the browser bundle. The smoke test credentials belong only in the staging environment secrets.

Configure [Google Cloud Workload Identity Federation](https://docs.cloud.google.com/iam/docs/workload-identity-federation-with-deployment-pipelines) with a Hosting deploy identity per environment. Restrict each service account's federation binding to this repository and its respective GitHub environment. Restrict staging to `main` and production to `v*` tags, using GitHub environment rules and provider conditions as available. Grant each service account the permissions needed to deploy Hosting in its own Firebase project. Set production required reviewers where supported and restrict who can create release tags.

1. Require the **Flutter checks** and **Browser and Firebase rules** workflow checks on `main`. PRs run both jobs with the emulator suite and can download a screenshot on browser failure.
2. After a push to `main` passes both checks, the workflow builds and uploads a staging artifact, deploys it to Hosting, then verifies sign-in and dashboard access with the staging account. Use the successful workflow run for that exact commit as the release record.
3. To release the staged commit, create a tag such as `v1.0.0` on it and run **Flutter Web** manually for that tag. For example, run `gh workflow run flutter-web.yml --ref v1.0.0` after pushing the tag. The workflow checks the commit's staging history, reruns CI, then builds and deploys the production bundle. The production smoke test verifies the deployed asset and the redirect from `/dashboard` to a configured login page.
4. If a release needs to be reverted, use **Roll back** in the production Firebase Hosting release history and verify the sign-in page and a protected URL. The Hosting release message and GitHub artifact identify the commit.
