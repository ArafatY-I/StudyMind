import 'dart:typed_data';

import 'package:hive_ce/hive.dart';

import '../domain/models.dart';
import '../domain/ports.dart';

/// Keeps indexes and lesson history on the device (IndexedDB on the web).
class HiveChatStore implements ChatStore {
  HiveChatStore(this.userId);

  final String userId;

  Future<LazyBox<dynamic>> _box() =>
      Hive.openLazyBox<dynamic>('studymind_chat_$userId');

  @override
  Future<DocumentIndex?> loadIndex(String documentId) async {
    final raw = await (await _box()).get('index:$documentId');
    if (raw is! Map) return null;
    return DocumentIndex(
      chunks: [
        for (final c in raw['chunks'] as List<dynamic>)
          Chunk.fromMap(c as Map<dynamic, dynamic>),
      ],
      vectors: [
        for (final v in raw['vectors'] as List<dynamic>)
          // Copied so the bytes are aligned for a Float32 view.
          Float32List.view(Uint8List.fromList(v as Uint8List).buffer),
      ].map((v) => List<double>.from(v)).toList(),
      chapters: [
        for (final c in raw['chapters'] as List<dynamic>)
          Chapter(
            (c as List<dynamic>)[0] as String,
            c[1] as int,
            c[2] as int,
          ),
      ],
    );
  }

  @override
  Future<void> saveIndex(String documentId, DocumentIndex index) async {
    await (await _box()).put('index:$documentId', {
      'chunks': [for (final c in index.chunks) c.toMap()],
      'vectors': [
        for (final v in index.vectors)
          Float32List.fromList(v).buffer.asUint8List(),
      ],
      'chapters': [
        for (final c in index.chapters) [c.title, c.page, c.depth],
      ],
    });
  }

  @override
  Future<List<Exchange>> loadHistory(String documentId) async {
    final raw = await (await _box()).get('history:$documentId');
    if (raw is! List) return [];
    return [
      for (final e in raw) Exchange.fromMap(e as Map<dynamic, dynamic>),
    ];
  }

  @override
  Future<void> saveHistory(String documentId, List<Exchange> history) async =>
      (await _box()).put(
        'history:$documentId',
        [for (final e in history) e.toMap()],
      );

  @override
  Future<void> remove(String documentId) async => (await _box())
      .deleteAll(['index:$documentId', 'history:$documentId']);
}
