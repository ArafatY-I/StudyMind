import 'package:cloud_firestore/cloud_firestore.dart';

import '../domain/feedback_sender.dart';

/// Feedback can be written by signed-in users and read only in the console.
class FirestoreFeedbackSender implements FeedbackSender {
  @override
  Future<void> send({
    required String userId,
    required String email,
    required int rating,
    required String message,
  }) =>
      FirebaseFirestore.instance.collection('feedback').add({
        'uid': userId,
        'email': email,
        'rating': rating,
        'message': message,
        'createdAt': FieldValue.serverTimestamp(),
      });
}
