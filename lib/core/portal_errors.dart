import 'package:firebase_core/firebase_core.dart';

String portalError(Object error, {String fallback = 'Please try again.'}) {
  if (error is! FirebaseException) return fallback;
  return switch (error.code) {
    'permission-denied' =>
      'Your account does not have permission to access these records.',
    'unavailable' || 'network-request-failed' || 'deadline-exceeded' =>
      'Could not connect to Firebase. Check your connection and try again.',
    'invalid-credential' ||
    'invalid-login-credentials' ||
    'wrong-password' ||
    'user-not-found' ||
    'invalid-email' => 'Invalid email or password.',
    'user-disabled' => 'This account has been disabled.',
    'too-many-requests' => 'Too many attempts. Try again later.',
    'operation-not-allowed' => 'Email and password sign-in is unavailable.',
    _ => fallback,
  };
}
