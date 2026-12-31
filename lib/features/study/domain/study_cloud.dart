/// Online copy of one user's study data. Each item is stored on its own.
abstract interface class StudyCloud {
  /// Everything of one kind, again after every change.
  Stream<List<Map<String, dynamic>>> watch(String kind);

  Future<void> put(String kind, Map<String, Map<String, Object?>> items);

  Future<void> remove(String kind, List<String> ids);
}
