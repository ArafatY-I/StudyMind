import '../../chat/domain/models.dart';
import '../../chat/domain/retrieval.dart';

/// Makes study material from passages. Returns unchecked items.
abstract interface class StudyGenerator {
  Future<List<dynamic>> generate({
    required String kind,
    required List<Chunk> sources,
    int count,
    String difficulty,
  });
}

/// Sends the chosen pages to the generator, part by part when they are long.
class StudyService {
  StudyService({required this.generator, required this.passages});

  static const partSize = 14;
  static const maxNoteParts = 4;

  final StudyGenerator generator;

  /// All passages of a document, in reading order.
  final Future<List<Chunk>> Function(String documentId) passages;

  Future<({List<dynamic> items, Map<String, int> pageOf, bool sampled})> make(
    String documentId, {
    required String kind,
    int? firstPage,
    int? lastPage,
    int count = 8,
    String difficulty = 'medium',
    void Function(String status)? onStatus,
  }) async {
    onStatus?.call('Reading the pages…');
    final inRange = [
      for (final c in await passages(documentId))
        if ((firstPage == null || c.page >= firstPage) &&
            (lastPage == null || c.page <= lastPage))
          c,
    ];
    if (inRange.isEmpty) {
      throw const ChatFailure(
        'There is no readable text on those pages. Scanned PDFs cannot be '
        'used here yet.',
      );
    }

    // Notes should cover everything; a quiz or deck only needs a fair sample.
    final room = kind == 'notes' ? partSize * maxNoteParts : partSize;
    final chosen = spread(inRange, room);
    final parts = (chosen.length / partSize).ceil();
    final items = <dynamic>[];
    for (var i = 0; i < parts; i++) {
      onStatus?.call(
        parts == 1 ? 'Writing…' : 'Writing part ${i + 1} of $parts…',
      );
      items.addAll(
        await generator.generate(
          kind: kind,
          sources: chosen.sublist(
            i * chosen.length ~/ parts,
            (i + 1) * chosen.length ~/ parts,
          ),
          count: count,
          difficulty: difficulty,
        ),
      );
    }
    return (
      items: items,
      pageOf: {for (final c in chosen) c.id: c.page},
      sampled: chosen.length < inRange.length,
    );
  }
}
