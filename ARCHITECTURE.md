# Architecture

`lib/main.dart` initializes the existing Firebase web app and installs the browser path URL strategy. Emulator builds use the fixed demo project and loopback ports. The portal fails closed when required Firebase settings are missing or initialization fails.

`lib/app` holds the Material 3 theme, GoRouter, and the admin shell. Firebase Auth emits session changes through a Riverpod provider. The router preserves a validated local destination during session checks and login, including the expense household query parameter. The responsive shell gives each route its own vertical scroll area and keeps the header fixed. Browser storage retains the legacy `kp_admin_theme` preference.

`lib/shared/admin_repository.dart` owns the Firestore reads. Models take document IDs from snapshot paths, normalize timestamp and numeric variants, and apply display defaults for incomplete records. Detail routes use the existing UID, household ID, and expense ID relationships. Firestore server reads are scoped to the active admin session and use the existing rules. The portal has no Firestore write methods.

List queries read one extra row to detect the next page and save the cursor used to start each page. Filters act on the current page and leave pagination available when no visible record matches. Expense household names are resolved concurrently and deduplicated within the active repository. List refresh clears the expense lookup cache. Route providers dispose when unused, and the app uses a single auth listener with on-demand Firestore reads.

The dashboard issues three count aggregations and fetches bounded recent samples in parallel. The chart groups financial dates by full calendar day, displays labels in local time, and includes a bucket for sample records without a transaction date. The finance sample and 50-record household ledger have the same limits as the source app. Views show explicit failures and retry controls when aggregate or detail reads fail.

Feature folders render the existing domain views. Shared components supply horizontal tables, status panels, badges, and responsive grids. Unit tests cover calculation and routing logic, widget tests cover form and layout state, and Playwright tests exercise the built app against the Firebase emulators.
