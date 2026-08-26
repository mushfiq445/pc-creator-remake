import 'package:firebase_auth/firebase_auth.dart';

/// Thin wrapper around Firebase Auth.
///
/// NOTE: Firebase Auth's email/password provider requires an email-shaped
/// identifier. The Login screen's "Username" field accepts either a plain
/// username (which we map to "username@nazah.app") or a full email address,
/// so staff can log in with something short like "admin" while Firebase
/// still gets a valid email under the hood. See README for how to create
/// staff accounts in the Firebase console.
class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  String _normalizeToEmail(String username) {
    final trimmed = username.trim();
    if (trimmed.contains('@')) return trimmed;
    return '$trimmed@nazah.app';
  }

  Future<UserCredential> signIn(String username, String password) async {
    final email = _normalizeToEmail(username);
    return _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  Future<void> signOut() => _auth.signOut();
}
