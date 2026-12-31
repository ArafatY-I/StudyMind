/// Delivers a student's feedback to the developer.
abstract interface class FeedbackSender {
  Future<void> send({
    required String userId,
    required String email,
    required int rating,
    required String message,
  });
}
