/// A passage from one page. A passage never crosses pages, so its page is exact.
class Chunk {
  const Chunk({required this.id, required this.page, required this.text});

  final String id;
  final int page;
  final String text;

  Map<String, Object> toMap() => {'id': id, 'page': page, 'text': text};

  factory Chunk.fromMap(Map<dynamic, dynamic> map) => Chunk(
        id: map['id'] as String,
        page: map['page'] as int,
        text: map['text'] as String,
      );
}

class Chapter {
  const Chapter(this.title, this.page, [this.depth = 0]);

  final String title;
  final int page;

  /// 0 for a top-level outline entry, 1 for one below it.
  final int depth;
}

enum Level { beginner, intermediate, advanced }

/// One arrow of a diagram.
typedef DiagramEdge = ({String from, String to, String label});

/// One paragraph of an answer.
class Segment {
  const Segment({
    required this.fromDocument,
    required this.text,
    this.pages = const [],
    this.quote,
    this.quotePage,
    this.diagram = const [],
  });

  final bool fromDocument;
  final String text;
  final List<int> pages;
  final String? quote;
  final int? quotePage;
  final List<DiagramEdge> diagram;

  Map<String, Object?> toMap() => {
        'fromDocument': fromDocument,
        'text': text,
        'pages': pages,
        'quote': quote,
        'quotePage': quotePage,
        'diagram': [
          for (final e in diagram) [e.from, e.to, e.label],
        ],
      };

  factory Segment.fromMap(Map<dynamic, dynamic> map) => Segment(
        fromDocument: map['fromDocument'] as bool,
        text: map['text'] as String,
        pages: [for (final p in map['pages'] as List<dynamic>) p as int],
        quote: map['quote'] as String?,
        quotePage: map['quotePage'] as int?,
        diagram: [
          for (final e in map['diagram'] as List<dynamic>? ?? const [])
            (
              from: (e as List<dynamic>)[0] as String,
              to: e[1] as String,
              label: e[2] as String,
            ),
        ],
      );
}

/// A question and the professor's lesson in reply.
class Exchange {
  const Exchange({required this.question, required this.answer, this.note});

  final String question;
  final List<Segment> answer;

  /// Tells the student about limits, such as only part of a range being read.
  final String? note;

  Map<String, Object?> toMap() => {
        'question': question,
        'answer': [for (final s in answer) s.toMap()],
        'note': note,
      };

  factory Exchange.fromMap(Map<dynamic, dynamic> map) => Exchange(
        question: map['question'] as String,
        answer: [
          for (final s in map['answer'] as List<dynamic>)
            Segment.fromMap(s as Map<dynamic, dynamic>),
        ],
        note: map['note'] as String?,
      );
}

/// An error whose message is safe to show to the user.
class ChatFailure implements Exception {
  const ChatFailure(this.message, {this.retryable = false});

  final String message;
  final bool retryable;

  @override
  String toString() => message;
}
