import 'dart:async';

import '../domain/auth_repository.dart';

/// Development fallback used when Firebase is not configured.
/// Passwords are not checked and no account is created.
class DemoAuthRepository implements AuthRepository {
  final _changes = StreamController<AppUser?>.broadcast();
  AppUser? _user;

  @override
  bool get isDemo => true;

  @override
  Stream<AppUser?> authState() => Stream.multi((listener) {
        listener.add(_user);
        final subscription = _changes.stream.listen(listener.add);
        listener.onCancel = subscription.cancel;
      });

  @override
  Future<String?> idToken() async => null;

  void _emit(AppUser? user) {
    _user = user;
    _changes.add(user);
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    _emit(AppUser(id: 'demo', email: email, displayName: 'Demo student'));
  }

  @override
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    _emit(AppUser(id: 'demo', email: email, displayName: name));
  }

  @override
  Future<void> signInWithGoogle() async {
    throw const AuthFailure('Google sign-in needs Firebase to be configured.');
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    throw const AuthFailure('Password reset needs Firebase to be configured.');
  }

  @override
  Future<void> signOut() async => _emit(null);
}
