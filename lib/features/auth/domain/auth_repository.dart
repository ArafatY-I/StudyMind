class AppUser {
  const AppUser({required this.id, required this.email, this.displayName = ''});

  final String id;
  final String email;
  final String displayName;
}

/// An error whose message is safe to show to the user.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract interface class AuthRepository {
  /// True when accounts are simulated and nothing goes to the cloud.
  bool get isDemo;

  Stream<AppUser?> authState();

  /// Proof of sign-in for our own server. Null without real accounts.
  Future<String?> idToken();

  Future<void> signIn({required String email, required String password});

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  });

  /// Sign in with a Google (Gmail) account. Web only for now.
  Future<void> signInWithGoogle();

  Future<void> sendPasswordReset(String email);

  Future<void> signOut();
}

abstract interface class ProfileRepository {
  Future<void> ensureProfile(AppUser user);
}
