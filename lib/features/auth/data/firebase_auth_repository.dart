import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../domain/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth);

  final FirebaseAuth _auth;

  @override
  bool get isDemo => false;

  // userChanges also fires when the display name is set after sign-up.
  @override
  Stream<AppUser?> authState() => _auth.userChanges().map(
        (user) => user == null
            ? null
            : AppUser(
                id: user.uid,
                email: user.email ?? '',
                displayName: user.displayName ?? '',
              ),
      );

  @override
  Future<String?> idToken() async => _auth.currentUser?.getIdToken();

  @override
  Future<void> signIn({required String email, required String password}) =>
      _guard(() => _auth.signInWithEmailAndPassword(
            email: email,
            password: password,
          ));

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) =>
      _guard(() async {
        final result = await _auth.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );
        await result.user?.updateDisplayName(name);
      });

  @override
  Future<void> signInWithGoogle() =>
      _guard(() => kIsWeb
          ? _auth.signInWithPopup(GoogleAuthProvider())
          : _auth.signInWithProvider(GoogleAuthProvider()));

  @override
  Future<void> sendPasswordReset(String email) =>
      _guard(() => _auth.sendPasswordResetEmail(email: email));

  @override
  Future<void> signOut() => _guard(_auth.signOut);

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_message(e.code));
    }
  }

  String _message(String code) => switch (code) {
        'invalid-credential' ||
        'wrong-password' ||
        'user-not-found' =>
          'Email or password is incorrect.',
        'email-already-in-use' => 'An account already uses that email.',
        'weak-password' => 'Choose a stronger password.',
        'invalid-email' => 'That email address is not valid.',
        'network-request-failed' => 'No connection. Check your internet.',
        'too-many-requests' => 'Too many attempts. Try again later.',
        'operation-not-allowed' =>
          'That sign-in method is not enabled in this Firebase project.',
        'popup-closed-by-user' ||
        'web-context-canceled' ||
        'cancelled-popup-request' =>
          'Google sign-in was cancelled.',
        'popup-blocked' =>
          'Allow pop-ups for this site, then try Google sign-in again.',
        'unauthorized-domain' =>
          'This web address is not authorized in Firebase yet.',
        'account-exists-with-different-credential' =>
          'That email already has a password account. Sign in with it.',
        _ => 'Sign-in failed ($code).',
      };
}
