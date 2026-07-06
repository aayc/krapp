import 'package:firebase_auth/firebase_auth.dart';

/// Provides the current user's id and guarantees a signed-in user.
///
/// Why anonymous auth (see docs/DECISIONS.md, ADR-0003): every write needs an
/// owner UID so security rules can attribute submissions and limit edits, but
/// we don't want a sign-up wall in front of a utility app. Anonymous auth gives
/// each device a stable UID with zero friction and is free.
abstract interface class AuthService {
  String? get uid;

  /// Ensures there is a signed-in user and returns the UID. Safe to call
  /// repeatedly — it no-ops if already signed in.
  Future<String> ensureSignedIn();
}

/// Firebase Anonymous Authentication implementation.
class FirebaseAuthService implements AuthService {
  FirebaseAuthService(this._auth);

  final FirebaseAuth _auth;

  @override
  String? get uid => _auth.currentUser?.uid;

  @override
  Future<String> ensureSignedIn() async {
    final existing = _auth.currentUser;
    if (existing != null) return existing.uid;
    final credential = await _auth.signInAnonymously();
    return credential.user!.uid;
  }
}
