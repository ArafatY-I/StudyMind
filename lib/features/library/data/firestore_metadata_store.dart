import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/library_ports.dart';
import '../domain/study_document.dart';

class FirestoreMetadataStore implements MetadataStore {
  FirestoreMetadataStore(String userId)
      : _documents = FirebaseFirestore.instance
            .collection('users')
            .doc(userId)
            .collection('documents');

  final CollectionReference<Map<String, dynamic>> _documents;

  @override
  Stream<List<StudyDocument>> watch() => _documents.snapshots().map(
        (snapshot) => [
          for (final doc in snapshot.docs)
            StudyDocument.fromMap(doc.id, doc.data()),
        ],
      );

  // Offline, a write is cached at once but its Future waits for the server,
  // so stop waiting after a moment. Quick errors (rules) still surface.
  Future<void> _queued(Future<void> write) =>
      write.timeout(const Duration(seconds: 3), onTimeout: () {});

  @override
  Future<void> save(StudyDocument document) =>
      _queued(_documents.doc(document.id).set(document.toMap()));

  @override
  Future<void> delete(String id) => _queued(_documents.doc(id).delete());
}
