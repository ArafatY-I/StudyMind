import 'models.dart';

/// Splits page texts into passages, preferring to break at sentence ends.
List<Chunk> chunkPages(
  List<String> pages, {
  int size = 1200,
  int overlap = 150,
}) {
  assert(overlap < size ~/ 2);
  final chunks = <Chunk>[];
  for (var i = 0; i < pages.length; i++) {
    final text = pages[i].replaceAll(RegExp(r'\s+'), ' ').trim();
    var start = 0;
    var part = 0;
    while (start < text.length) {
      var end = start + size;
      if (end >= text.length) {
        end = text.length;
      } else {
        final sentence = text.lastIndexOf('. ', end);
        final space = text.lastIndexOf(' ', end);
        if (sentence > start + size ~/ 2) {
          end = sentence + 1;
        } else if (space > start + size ~/ 2) {
          end = space;
        }
      }
      chunks.add(
        Chunk(
          id: 'p${i + 1}c${part++}',
          page: i + 1,
          text: text.substring(start, end).trim(),
        ),
      );
      if (end == text.length) break;
      start = end - overlap;
    }
  }
  return chunks;
}
