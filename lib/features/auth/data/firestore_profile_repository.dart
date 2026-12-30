import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/auth_repository.dart';

class FirestoreProfileRepository implements ProfileRepository {
  @override
  Future<void> ensureProfile(AppUser user) async {
    final doc = FirebaseFirestore.instance.collection('users').doc(user.id);
    final snapshot = await doc.get();
    await doc.set({
      'displayName': user.displayName,
      'email': user.email,
      'updatedAt': FieldValue.serverTimestamp(),
      if (!snapshot.exists) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}
