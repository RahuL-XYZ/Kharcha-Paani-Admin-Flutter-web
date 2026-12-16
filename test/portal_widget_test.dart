import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharcha_paani_admin_flutter/app/app.dart';
import 'package:kharcha_paani_admin_flutter/app/router.dart';
import 'package:kharcha_paani_admin_flutter/core/shimmer.dart';
import 'package:kharcha_paani_admin_flutter/features/auth/auth.dart';
import 'package:kharcha_paani_admin_flutter/shared/admin_repository.dart';
import 'package:kharcha_paani_admin_flutter/shared/models.dart';
import 'package:material_ui/material_ui.dart';

class _FakeAuth extends AuthGateway {
  _FakeAuth({this.user}) : super(null);

  final changes = StreamController<AdminSession?>.broadcast();
  AdminSession? user;
  Completer<void>? pendingSignIn;
  int signInAttempts = 0;

  @override
  bool get configured => true;

  @override
  Stream<AdminSession?> sessions() async* {
    yield user;
    yield* changes.stream;
  }

  @override
  Future<void> signIn(String email, String password) async {
    signInAttempts++;
    final pending = pendingSignIn;
    if (pending != null) await pending.future;
    user = AdminSession(
      uid: email,
      email: email,
      isAdmin: email.startsWith('admin@'),
    );
    changes.add(user);
  }

  @override
  Future<void> signOut() async {
    user = null;
    changes.add(null);
  }
}

class _Cursor extends Fake implements PageCursor {}

const _admin = AdminSession(
  uid: 'admin',
  email: 'admin@example.org',
  isAdmin: true,
);
final _emptyDashboard = DashboardSummary(
  users: 0,
  households: 0,
  expenses: 0,
  recentUsers: [],
  recentHouseholds: [],
  sample: [],
  latestSample: true,
);

Future<void> _mount(
  WidgetTester tester,
  _FakeAuth auth, {
  int width = 1200,
  RecordPage<Household> Function()? loadHouseholds,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width.toDouble(), 900);
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  addTearDown(() => unawaited(auth.changes.close()));
  final cursor = _Cursor();
  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        authGatewayProvider.overrideWithValue(auth),
        dashboardProvider.overrideWith((ref) => _emptyDashboard),
        usersProvider.overrideWith(
          (ref, page) => page == null
              ? (
                  rows: [
                    UserRecord('amy', {
                      'name': 'Amy Example',
                      'email': 'amy@example.org',
                    }),
                    UserRecord('ben', {
                      'name': 'Ben Example',
                      'email': 'ben@example.org',
                    }),
                  ],
                  next: cursor,
                )
              : (
                  rows: [
                    UserRecord('cal', {'name': 'Cal Example'}),
                  ],
                  next: null,
                ),
        ),
        householdsProvider.overrideWith(
          (ref, _) =>
              loadHouseholds?.call() ?? (rows: <Household>[], next: null),
        ),
        userDetailsProvider.overrideWith(
          (ref, id) => (
            user: UserRecord(id, {'name': 'Amy Example'}),
            households: [
              Household('g1', {'name': 'Shared Flat'}),
            ],
          ),
        ),
      ],
      child: const PortalApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _login(WidgetTester tester, String email) async {
  final fields = find.byType(TextFormField);
  await tester.enterText(fields.first, email);
  await tester.enterText(fields.last, 'fixture-${email.length}');
  await tester.tap(find.text('Sign In as Admin'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'validates form, toggles password, rejects non-admin and signs out',
    (tester) async {
      await _mount(tester, _FakeAuth());
      await tester.tap(find.text('Sign In as Admin'));
      await tester.pumpAndSettle();
      expect(find.text('Please enter a valid email address'), findsOneWidget);
      expect(
        find.text('Password must be at least 6 characters'),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Show password'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Hide password'), findsOneWidget);
      await _login(tester, 'member@example.org');
      expect(find.text('Administrator Access Required'), findsOneWidget);
      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();
      expect(find.text('Sign In as Admin'), findsOneWidget);
    },
  );

  testWidgets('blocks duplicate sign-in while loading and allows a retry', (
    tester,
  ) async {
    final pending = Completer<void>();
    final auth = _FakeAuth()..pendingSignIn = pending;
    await _mount(tester, auth);
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'admin@example.org');
    await tester.enterText(fields.last, 'fixture-password');
    final submit = find.text('Sign In as Admin');
    await tester.tap(submit);
    await tester.tap(submit);
    await tester.pump();

    expect(auth.signInAttempts, 1);
    expect(find.byType(Shimmer), findsOneWidget);
    final loadingButton = find.ancestor(
      of: find.text('Signing in…'),
      matching: find.byWidgetPredicate((widget) => widget is FilledButton),
    );
    expect(tester.widget<FilledButton>(loadingButton).onPressed, isNull);
    expect(
      tester.widgetList<TextFormField>(fields).map((field) => field.enabled),
      everyElement(isFalse),
    );

    auth.pendingSignIn = null;
    pending.completeError(FirebaseAuthException(code: 'invalid-credential'));
    await tester.pumpAndSettle();
    expect(find.text('Invalid email or password.'), findsOneWidget);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(auth.signInAttempts, 2);
    expect(find.text('Dashboard Overview'), findsOneWidget);
  });

  testWidgets('mobile drawer, search, previous pagination and query error', (
    tester,
  ) async {
    var requests = 0;
    await _mount(
      tester,
      _FakeAuth(user: _admin),
      width: 390,
      loadHouseholds: () {
        if (++requests == 1) throw StateError('test error');
        return (rows: [], next: null);
      },
    );
    expect(find.text('Dashboard Overview'), findsOneWidget);
    expect(find.text('No expenses recorded'), findsOneWidget);
    Future<void> open(String label) async {
      await tester.tap(find.byTooltip('Open navigation menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).first);
      await tester.pumpAndSettle();
    }

    await open('Users');
    await tester.enterText(find.byType(TextField), 'ben');
    await tester.pumpAndSettle();
    expect(find.text('Amy Example'), findsNothing);
    expect(find.text('Ben Example'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('No users found'), findsOneWidget);
    await tester.tap(find.text('Previous'));
    await tester.pumpAndSettle();
    expect(find.text('Ben Example'), findsOneWidget);
    await open('Groups');
    expect(find.text('Failed to Load Households'), findsOneWidget);
    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();
    expect(requests, 2);
    expect(find.text('No households found'), findsOneWidget);
  });

  testWidgets(
    'unauthenticated deep link opens the intended details after admin login',
    (tester) async {
      await _mount(tester, _FakeAuth());
      final context = tester.element(find.byType(PortalApp));
      final router = ProviderScope.containerOf(context).read(routerProvider);
      router.go('/users/amy');
      await tester.pumpAndSettle();
      expect(find.text('Sign In as Admin'), findsOneWidget);
      await _login(tester, 'admin@example.org');
      expect(find.text('Associated Households'), findsOneWidget);
      expect(find.text('Shared Flat'), findsOneWidget);
      await tester.tap(find.text('Sign Out'));
      await tester.pumpAndSettle();
      expect(find.text('Sign In as Admin'), findsOneWidget);
      expect(find.text('Shared Flat'), findsNothing);
    },
  );
}
