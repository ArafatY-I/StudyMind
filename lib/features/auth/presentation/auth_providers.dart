import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => throw UnimplementedError('Override in main()'),
);

/// Null in demo mode.
final profileRepositoryProvider = Provider<ProfileRepository?>((ref) => null);

final authStateProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authRepositoryProvider).authState(),
);

/// Writes the signed-in user's profile to the cloud, if there is a cloud.
final profileSyncProvider = FutureProvider<bool>((ref) async {
  final user = ref.watch(authStateProvider).value;
  final repository = ref.watch(profileRepositoryProvider);
  if (user == null || repository == null) return false;
  await repository.ensureProfile(user);
  return true;
});
