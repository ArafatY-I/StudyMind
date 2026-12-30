import 'dart:math';

import 'models.dart';

typedef PageRange = ({int first, int last});

/// Finds "page 12", "pages 20–35" or "chapter 3" in a question.
PageRange? requestedPages(
  String question,
  List<Chapter> chapters,
  int pageCount,
) {
  PageRange? clamp(int first, int last) {
    if (first > last) (first, last) = (last, first);
    if (first < 1 || first > pageCount) return null;
    return (first: first, last: min(last, pageCount));
  }

  final pages = RegExp(
    r'\bp(?:ages?|p?\.)\s*(\d+)(?:\s*(?:-|–|—|to|and)\s*(\d+))?',
    caseSensitive: false,
  ).firstMatch(question);
  if (pages != null) {
    final first = int.tryParse(pages[1]!);
    if (first == null) return null;
    return clamp(first, int.tryParse(pages[2] ?? '') ?? first);
  }

  final chapter = RegExp(r'\bchapter\s+(\d+)\b', caseSensitive: false)
      .firstMatch(question);
  if (chapter == null) return null;
  final number = chapter[1]!;
  final title = RegExp(
    '^\\s*(?:chapter\\s+)?$number(?!\\d|\\.\\d)',
    caseSensitive: false,
  );
  final index = chapters.indexWhere((c) => title.hasMatch(c.title));
  if (index < 0) return null;
  final first = chapters[index].page;
  // Subsections do not end a chapter.
  final next = chapters
      .skip(index + 1)
      .where((c) => c.depth <= chapters[index].depth && c.page > first);
  return clamp(first, next.isEmpty ? pageCount : next.first.page - 1);
}

double cosine(List<double> a, List<double> b) {
  var dot = 0.0, na = 0.0, nb = 0.0;
  for (var i = 0; i < min(a.length, b.length); i++) {
    dot += a[i] * b[i];
    na += a[i] * a[i];
    nb += b[i] * b[i];
  }
  return na == 0 || nb == 0 ? 0 : dot / sqrt(na * nb);
}

/// The passages most similar to the question, in reading order.
List<Chunk> mostSimilar(
  List<Chunk> chunks,
  List<List<double>> vectors,
  List<double> query, {
  int count = 8,
}) {
  final scores = [for (final v in vectors) cosine(v, query)];
  final order = List.generate(scores.length, (i) => i)
    ..sort((a, b) => scores[b].compareTo(scores[a]));
  final best = order.take(count).toList()..sort();
  return [for (final i in best) chunks[i]];
}

/// At most [count] items spread evenly from start to end.
List<T> spread<T>(List<T> items, int count) {
  if (items.length <= count) return items;
  return [
    for (var i = 0; i < count; i++)
      items[(i * (items.length - 1) / (count - 1)).round()],
  ];
}

/// Whether the question is probably about something visual.
bool asksAboutVisual(String question) => RegExp(
      r'\b(diagram|figure|fig\.|chart|graph|image|picture|table|drawing)s?\b',
      caseSensitive: false,
    ).hasMatch(question);

const _filler = {
  'a', 'all', 'an', 'and', 'are', 'brief', 'briefly', 'can', 'complete',
  'concepts', 'detail', 'detailed', 'details', 'document', 'draw', 'entire',
  'everything', 'file', 'for', 'full', 'give', 'i', 'ideas', 'in', 'is', 'it',
  'its', 'key', 'lecture', 'main', 'make', 'me', 'my', 'notes', 'of', 'pdf',
  'please', 'points', 'provide', 'short', 'show', 'slides', 'the', 'this',
  'topic', 'topics', 'what', 'whole', 'wise', 'write', 'you', 'book',
};

/// True when [keyword] is asked for and no particular subject is named.
bool _aboutEverything(String question, RegExp keyword) {
  final text = question.toLowerCase();
  if (!keyword.hasMatch(text)) return false;
  return text
      .replaceAll(keyword, ' ')
      .split(RegExp(r'[^\p{L}\p{M}\p{N}]+', unicode: true))
      .every((word) => word.isEmpty || _filler.contains(word));
}

/// "Summarize this PDF", but not "summarize backpropagation".
bool asksForWholeSummary(String question) => _aboutEverything(
      question,
      RegExp(
        r'\b(summar(y|ies|ise|ize)|overview|outline|main (ideas|points|topics))\b',
      ),
    );

/// "Draw a diagram of this document", with no particular subject.
bool asksForWholeDiagram(String question) => _aboutEverything(
      question,
      RegExp(r'\b(diagram|flow ?chart|mind ?map|concept map)\b'),
    );

/// "Explain this figure": something on the page the student is reading.
bool pointsAtCurrentPage(String question) => RegExp(
      r'\bthis (page|diagram|figure|chart|graph|image|picture|table)\b',
      caseSensitive: false,
    ).hasMatch(question);
