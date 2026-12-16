import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kharcha_paani_admin_flutter/app/router.dart';
import 'package:kharcha_paani_admin_flutter/core/formatting.dart';
import 'package:kharcha_paani_admin_flutter/core/portal_errors.dart';
import 'package:kharcha_paani_admin_flutter/features/auth/auth.dart';
import 'package:kharcha_paani_admin_flutter/features/auth/login_validators.dart';
import 'package:kharcha_paani_admin_flutter/features/expenses/expenses_pages.dart';
import 'package:kharcha_paani_admin_flutter/shared/models.dart';

void main() {
  const admin = AdminSession(uid: 'admin', isAdmin: true);
  const regular = AdminSession(uid: 'regular', isAdmin: false);

  test('validates trimmed email and password length boundaries', () {
    for (final email in [
      null,
      '',
      '  ',
      'admin',
      'admin@example',
      'a b@c.de',
    ]) {
      expect(validateLoginEmail(email), 'Please enter a valid email address');
    }
    expect(validateLoginEmail('  admin+qa@example.test  '), isNull);
    for (final password in [null, '', 'abcde']) {
      expect(
        validateLoginPassword(password),
        'Password must be at least 6 characters',
      );
    }
    expect(validateLoginPassword('abcde '), isNull);
  });

  test('maps Firebase failures to safe messages and preserves the fallback', () {
    const cases = {
      'invalid-credential': 'Invalid email or password.',
      'user-not-found': 'Invalid email or password.',
      'network-request-failed':
          'Could not connect to Firebase. Check your connection and try again.',
      'permission-denied':
          'Your account does not have permission to access these records.',
      'too-many-requests': 'Too many attempts. Try again later.',
    };
    for (final MapEntry(key: code, value: message) in cases.entries) {
      expect(
        portalError(FirebaseException(plugin: 'firebase', code: code)),
        message,
      );
    }
    final unknown = FirebaseException(plugin: 'firebase', code: 'unknown');
    expect(portalError(unknown), 'Please try again.');
    expect(portalError(StateError('internal'), fallback: 'Retry'), 'Retry');
  });

  test(
    'guards a direct expense URL and restores its complete household context',
    () {
      final destination = Uri.parse('/expenses/record?householdId=h%2B1');
      final loading = Uri.parse(
        sessionRedirect(destination, const AsyncLoading())!,
      );
      expect(loading.path, '/session');
      final login = Uri.parse(sessionRedirect(loading, const AsyncData(null))!);
      expect(login.path, '/login');
      expect(login.queryParameters['next'], destination.toString());
      expect(
        sessionRedirect(login, const AsyncData(admin)),
        destination.toString(),
      );
      expect(sessionRedirect(destination, const AsyncData(admin)), isNull);
    },
  );

  test('denies an ordinary user, session error and external return path', () {
    final dashboard = Uri.parse('/dashboard');
    final unauthorized = Uri.parse(
      sessionRedirect(dashboard, const AsyncData(regular))!,
    );
    expect(unauthorized.path, '/unauthorized');
    expect(sessionRedirect(unauthorized, const AsyncData(regular)), isNull);
    expect(
      sessionRedirect(unauthorized, const AsyncData(null)),
      startsWith('/login'),
    );
    expect(
      sessionRedirect(
        dashboard,
        AsyncError(StateError('token error'), StackTrace.empty),
      ),
      startsWith('/session'),
    );
    for (final next in [
      'https://example.com',
      '//example.com',
      '/users/a%2Fb',
      '/login',
    ]) {
      expect(
        sessionRedirect(
          Uri(path: '/login', queryParameters: {'next': next}),
          const AsyncData(admin),
        ),
        '/dashboard',
      );
    }
  });

  test('decodes legacy amounts, date shapes and household member counts', () {
    final time = DateTime(2026, 5, 7, 11, 30);
    expect(parseDate(Timestamp.fromDate(time)), time);
    expect(parseDate({'seconds': time.millisecondsSinceEpoch ~/ 1000}), time);
    expect(parseDate(time.toIso8601String()), time);
    expect(parseDate(time.millisecondsSinceEpoch), time);
    expect(parseDate('unknown'), isNull);
    expect(dateLabel(time, short: true), '7 May 2026');
    expect(money(123456.5), '₹1,23,456.50');
    expect(numberValue('not an amount'), 0);
    expect(numberValue(double.infinity), 0);
    expect(
      Household('g', {
        'memberCount': 7,
        'memberIds': ['a', 'b'],
      }).memberCount,
      2,
    );
    expect(Household('g', {'memberCount': '7'}).memberCount, 7);
  });

  test('totals the sample and sorts daily buckets across years', () {
    final sample = [
      Expense('a', 'g', {'amount': '200.50', 'date': '2026-01-03'}),
      Expense('b', 'g', {'amount': 90, 'date': '2025-12-30'}),
      Expense('c', 'g', {'amount': -15, 'date': '2026-01-03'}),
      Expense('d', 'g', {'amount': 10}),
    ];
    final summary = DashboardSummary(
      users: 15,
      households: 12,
      expenses: 75,
      recentUsers: [],
      recentHouseholds: [],
      sample: sample,
      latestSample: true,
    );
    expect(summary.volume, 285.5);
    expect(summary.expenses, 75);
    expect(summary.trend, [
      (label: '30 Dec', amount: 90),
      (label: '3 Jan', amount: 185.5),
      (label: 'Recent', amount: 10),
    ]);
  });

  test('matches page-local searches and encodes expense links', () {
    expect(matchesSearch(' tEsT ', [null, 'Test@Example.test']), isTrue);
    expect(matchesSearch('missing', ['other']), isFalse);
    expect(matchesSearch('  ', []), isTrue);
    final link = Uri.parse(
      expenseLocation(Expense('a + b', 'house & home', {})),
    );
    expect(link.pathSegments, ['expenses', 'a + b']);
    expect(link.queryParameters['householdId'], 'house & home');
  });
}
