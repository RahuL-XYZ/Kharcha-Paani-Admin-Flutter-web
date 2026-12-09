import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class AdminSession {
  const AdminSession({
    required this.uid,
    required this.isAdmin,
    this.email,
    this.name,
  });

  final String uid;
  final bool isAdmin;
  final String? email;
  final String? name;
}

class AuthGateway {
  AuthGateway(this._auth);

  final FirebaseAuth? _auth;
  bool get configured => _auth != null;

  Stream<AdminSession?> sessions() {
    final auth = _auth;
    if (auth == null) return Stream.value(null);
    String? checkedUid;
    return auth.idTokenChanges().asyncMap((user) async {
      if (user == null) {
        checkedUid = null;
        return null;
      }
      final refresh = checkedUid != user.uid;
      checkedUid = user.uid;
      final token = await user.getIdTokenResult(refresh);
      if (auth.currentUser?.uid != user.uid) return null;
      return AdminSession(
        uid: user.uid,
        isAdmin: token.claims?['admin'] == true,
        email: user.email,
        name: user.displayName,
      );
    });
  }

  Future<void> signIn(String email, String password) async {
    final auth = _auth;
    if (auth == null) throw StateError('Firebase is unconfigured.');
    await auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> signOut() async {
    await _auth?.signOut();
  }
}

final authGatewayProvider = Provider<AuthGateway>((ref) => AuthGateway(null));
final sessionProvider = StreamProvider<AdminSession?>(
  (ref) => ref.watch(authGatewayProvider).sessions(),
  retry: (_, _) => null,
);
