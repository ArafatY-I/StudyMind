import 'dart:async';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/library_ports.dart';
import '../domain/study_document.dart';

/// Keeps document details on this device. Used when there is no Firebase.
class LocalMetadataStore implements MetadataStore {
  LocalMetadataStore(this._prefs, String userId) : _key = 'library_$userId';

  final SharedPreferences _prefs;
  final String _key;
  final _changes = StreamController<List<StudyDocument>>.broadcast();

  List<StudyDocument> _read() {
    final raw = _prefs.getString(_key);
    if (raw == null) return [];
    final map = jsonDecode(raw) as Map<String, dynamic>;
    return [
      for (final entry in map.entries)
        StudyDocument.fromMap(
          entry.key,
          entry.value as Map<String, dynamic>,
        ),
    ];
  }

  Future<void> _write(List<StudyDocument> documents) async {
    await _prefs.setString(
      _key,
      jsonEncode({for (final d in documents) d.id: d.toMap()}),
    );
    _changes.add(documents);
  }

  @override
  Stream<List<StudyDocument>> watch() => Stream.multi((listener) {
        final subscription = _changes.stream.listen(listener.add);
        listener.onCancel = subscription.cancel;
        listener.add(_read());
      });

  @override
  Future<void> save(StudyDocument document) => _write([
        ..._read().where((d) => d.id != document.id),
        document,
      ]);

  @override
  Future<void> delete(String id) =>
      _write(_read().where((d) => d.id != id).toList());
}
