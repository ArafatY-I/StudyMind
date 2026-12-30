class StudyDocument {
  const StudyDocument({
    required this.id,
    required this.title,
    required this.pageCount,
    required this.sizeBytes,
    required this.createdAt,
    this.subject = '',
    this.lastPage = 1,
    this.lastOpenedAt,
  });

  final String id;
  final String title;
  final String subject;
  final int pageCount;
  final int sizeBytes;
  final DateTime createdAt;
  final int lastPage;
  final DateTime? lastOpenedAt;

  StudyDocument copyWith({
    String? title,
    String? subject,
    int? lastPage,
    DateTime? lastOpenedAt,
  }) =>
      StudyDocument(
        id: id,
        title: title ?? this.title,
        subject: subject ?? this.subject,
        pageCount: pageCount,
        sizeBytes: sizeBytes,
        createdAt: createdAt,
        lastPage: lastPage ?? this.lastPage,
        lastOpenedAt: lastOpenedAt ?? this.lastOpenedAt,
      );

  Map<String, Object?> toMap() => {
        'title': title,
        'subject': subject,
        'pageCount': pageCount,
        'sizeBytes': sizeBytes,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'lastPage': lastPage,
        'lastOpenedAt': lastOpenedAt?.millisecondsSinceEpoch,
      };

  factory StudyDocument.fromMap(String id, Map<String, dynamic> map) {
    DateTime? date(Object? value) => value is int
        ? DateTime.fromMillisecondsSinceEpoch(value)
        : null;
    return StudyDocument(
      id: id,
      title: map['title'] as String? ?? 'Untitled',
      subject: map['subject'] as String? ?? '',
      pageCount: map['pageCount'] as int? ?? 0,
      sizeBytes: map['sizeBytes'] as int? ?? 0,
      createdAt: date(map['createdAt']) ?? DateTime(2026),
      lastPage: map['lastPage'] as int? ?? 1,
      lastOpenedAt: date(map['lastOpenedAt']),
    );
  }
}

/// Newest first, filtered by a title or subject search and an exact subject.
List<StudyDocument> filterDocuments(
  List<StudyDocument> documents, {
  String query = '',
  String? subject,
}) {
  final needle = query.trim().toLowerCase();
  return [
    for (final d in documents)
      if ((subject == null || d.subject == subject) &&
          (needle.isEmpty ||
              d.title.toLowerCase().contains(needle) ||
              d.subject.toLowerCase().contains(needle)))
        d,
  ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
}
