import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/auth_repository.dart';

class FirestoreProfileRepository implements ProfileRepository {
  @override
  Future<void> ensureProfile(AppUser user) async {
    final doc = FirebaseFirestore.instance.collection('users').doc(user.id);
    final snapshot = await doc.get();
    await doc.set({
      // The security rules allow at most 80 characters.
      'displayName': user.displayName.length > 80
          ? user.displayName.substring(0, 80)
          : user.displayName,
      'email': user.email,
      'updatedAt': FieldValue.serverTimestamp(),
      if (!snapshot.exists) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
