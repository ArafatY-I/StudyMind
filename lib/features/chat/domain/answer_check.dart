import 'models.dart';

String _plain(String text) =>
    text.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

/// Turns the model's reply into segments the app can trust:
/// page numbers come only from passages that were really sent, a quote
/// survives only if it appears word for word in a cited passage, and a claim
/// with no valid source is not labelled as coming from the document.
List<Segment> checkAnswer(
  List<dynamic> raw,
  List<Chunk> sources, {
  int? imagePage,
}) {
  final byId = {for (final c in sources) c.id: c};
  final result = <Segment>[];
  for (final item in raw) {
    if (item is! Map) continue;
    final text = item['text'];
    if (text is! String || text.trim().isEmpty) continue;

    final cites = item['cites'] is List ? item['cites'] as List : const [];
    final cited = <Chunk>[
      for (final id in cites)
        if (byId[id] != null) byId[id]!,
    ];
    final fromDocument = item['kind'] == 'document' &&
        (cited.isNotEmpty || (imagePage != null && cites.contains('image')));

    String? quote;
    int? quotePage;
    final claimed = item['quote'];
    if (fromDocument && claimed is String && _plain(claimed).length >= 8) {
      for (final chunk in cited) {
        if (_plain(chunk.text).contains(_plain(claimed))) {
          quote = claimed.trim();
          quotePage = chunk.page;
          break;
        }
      }
    }

    final pages = fromDocument
        ? ({
            for (final c in cited) c.page,
            if (imagePage != null && cites.contains('image')) imagePage,
          }.toList()
          ..sort())
        : <int>[];
    result.add(
      Segment(
        fromDocument: fromDocument,
        text: text.trim(),
        pages: pages,
        quote: quote,
        quotePage: quotePage,
      ),
    );
  }
  return result;
}
