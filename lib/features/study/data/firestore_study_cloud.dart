import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/study_cloud.dart';

/// Keeps study data under users/{uid}/{kind}/{id}.
class FirestoreStudyCloud implements StudyCloud {
  FirestoreStudyCloud(this.userId);

  final String userId;

  CollectionReference<Map<String, dynamic>> _collection(String kind) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(userId)
          .collection(kind);

  @override
  Stream<List<Map<String, dynamic>>> watch(String kind) {
    // Sessions pile up, so only the recent ones are read.
    final Query<Map<String, dynamic>> query = kind == 'sessions'
        ? _collection(kind).orderBy('start', descending: true).limit(500)
        : _collection(kind);
    return query
        .snapshots()
        .map((snapshot) => [for (final d in snapshot.docs) d.data()]);
  }

  /// A batch holds at most 500 writes.
  Future<void> _batched<T>(
    List<T> items,
    void Function(WriteBatch batch, T item) write,
  ) async {
    for (var i = 0; i < items.length; i += 400) {
      final batch = FirebaseFirestore.instance.batch();
      for (final item in items.skip(i).take(400)) {
        write(batch, item);
      }
      await batch.commit();
    }
  }

  @override
  Future<void> put(String kind, Map<String, Map<String, Object?>> items) =>
      _batched(
        items.entries.toList(),
        (batch, e) => batch.set(_collection(kind).doc(e.key), e.value),
      );

  @override
  Future<void> remove(String kind, List<String> ids) => _batched(
        ids,
        (batch, id) => batch.delete(_collection(kind).doc(id)),
      );
}
