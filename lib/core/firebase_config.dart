import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

const useEmulators = bool.fromEnvironment('FIREBASE_EMULATORS');
const emulatorProjectId = 'demo-kharcha-paani';

Future<FirebaseAuth?> initializeFirebase() async {
  const apiKey = String.fromEnvironment('VITE_FIREBASE_API_KEY');
  const appId = String.fromEnvironment('VITE_FIREBASE_APP_ID');
  const projectId = String.fromEnvironment('VITE_FIREBASE_PROJECT_ID');
  const senderId = String.fromEnvironment('VITE_FIREBASE_MESSAGING_SENDER_ID');
  if (!useEmulators && [apiKey, appId, projectId, senderId].contains('')) {
    return null;
  }

  await Firebase.initializeApp(
    options: useEmulators
        ? const FirebaseOptions(
            apiKey: 'demo-key',
            appId: '1:123456789:web:0123456789',
            messagingSenderId: '123456789',
            projectId: emulatorProjectId,
          )
        : const FirebaseOptions(
            apiKey: apiKey,
            appId: appId,
            projectId: projectId,
            messagingSenderId: senderId,
            authDomain: String.fromEnvironment('VITE_FIREBASE_AUTH_DOMAIN'),
            storageBucket: String.fromEnvironment(
              'VITE_FIREBASE_STORAGE_BUCKET',
            ),
          ),
  );
  final auth = FirebaseAuth.instance;
  if (useEmulators) {
    await auth.useAuthEmulator('127.0.0.1', 9099);
    FirebaseFirestore.instance.useFirestoreEmulator('127.0.0.1', 8080);
  }
  await auth.setPersistence(Persistence.LOCAL);
  return auth;
}
