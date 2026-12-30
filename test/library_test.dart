import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studymind/features/library/data/local_metadata_store.dart';
import 'package:studymind/features/library/domain/library_ports.dart';
import 'package:studymind/features/library/domain/library_service.dart';
import 'package:studymind/features/library/domain/study_document.dart';

class _Files implements DocumentFileStore {
  _Files(this.root);

  final Directory root;

  @override
  Future<String> pdfPath(String id) async => '${root.path}/$id.pdf';
  @override
  Future<String> thumbnailPath(String id) async => '${root.path}/$id.png';
  @override
  Future<void> importPdf(String id, String sourcePath) async {
    await File(sourcePath).copy(await pdfPath(id));
  }

  @override
  Future<bool> hasPdf(String id) async => File(await pdfPath(id)).exists();
  @override
  Future<void> remove(String id) async {
    final file = File(await pdfPath(id));
    if (await file.exists()) await file.delete();
  }
}

class _Inspector implements PdfInspector {
  bool fail = false;

  @override
  Future<int> inspect(String pdfPath, String thumbnailPath) async {
    if (fail) throw Exception('damaged');
    return 12;
  }
}

void main() {
  late Directory root;
  late Directory stored;
  late LocalMetadataStore metadata;
  late _Inspector inspector;
  late LibraryService service;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    root = await Directory.systemTemp.createTemp('studymind');
    stored = await Directory('${root.path}/stored').create();
    metadata =
        LocalMetadataStore(await SharedPreferences.getInstance(), 'u1');
    inspector = _Inspector();
    service = LibraryService(
      metadata: metadata,
      files: _Files(stored),
      inspector: inspector,
    );
  });

  tearDown(() => root.delete(recursive: true));

  Future<String> source(String content) async {
    final file = File('${root.path}/in.pdf');
    await file.writeAsString(content);
    return file.path;
  }

  test('adds, remembers the page and deletes', () async {
    final added = await service.add(
      sourcePath: await source('%PDF-1.7 test'),
      fileName: 'Networks.PDF',
    );
    expect(added.title, 'Networks');
    expect(added.pageCount, 12);

    await service.recordPage(added, 7);
    final saved = (await metadata.watch().first).single;
    expect(saved.lastPage, 7);
    expect(saved.lastOpenedAt, isNotNull);

    await service.delete(added.id);
    expect(await metadata.watch().first, isEmpty);
    expect(stored.listSync(), isEmpty);
  });

  test('rejects a file that is not a PDF', () async {
    await expectLater(
      service.add(sourcePath: await source('hello'), fileName: 'x.pdf'),
      throwsA(isA<LibraryFailure>()),
    );
    expect(stored.listSync(), isEmpty);
  });

  test('cleans up when the PDF cannot be opened', () async {
    inspector.fail = true;
    await expectLater(
      service.add(sourcePath: await source('%PDF-1.7'), fileName: 'x.pdf'),
      throwsA(isA<LibraryFailure>()),
    );
    expect(stored.listSync(), isEmpty);
    expect(await metadata.watch().first, isEmpty);
  });

  test('searches title and subject, newest first', () {
    StudyDocument doc(String id, String title, String subject, int day) =>
        StudyDocument(
          id: id,
          title: title,
          subject: subject,
          pageCount: 1,
          sizeBytes: 1,
          createdAt: DateTime(2026, 1, day),
        );
    final all = [
      doc('a', 'Graphs', 'Algorithms', 1),
      doc('b', 'Routing', 'Networks', 2),
    ];
    expect(filterDocuments(all).map((d) => d.id), ['b', 'a']);
    expect(filterDocuments(all, query: 'network').single.id, 'b');
    expect(filterDocuments(all, subject: 'Algorithms').single.id, 'a');
  });
}
