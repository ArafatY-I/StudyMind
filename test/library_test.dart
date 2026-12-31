import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:studymind/features/library/data/local_metadata_store.dart';
import 'package:studymind/features/library/domain/library_ports.dart';
import 'package:studymind/features/library/domain/library_service.dart';
import 'package:studymind/features/library/domain/study_document.dart';

class _Files implements DocumentFileStore {
  final pdfs = <String, Uint8List>{};

  @override
  Future<void> importPdf(String id, PickedPdf pdf) async {
    pdfs[id] = Uint8List.fromList([await for (final c in pdf.read()) ...c]);
  }

  @override
  Future<PdfSource?> open(String id) async {
    final bytes = pdfs[id];
    return bytes == null ? null : PdfFromBytes(bytes, id);
  }

  @override
  Future<void> saveThumbnail(String id, Uint8List png) async {}
  @override
  Future<Uint8List?> readThumbnail(String id) async => null;
  @override
  Future<void> remove(String id) async => pdfs.remove(id);
}

class _Inspector implements PdfInspector {
  bool fail = false;

  @override
  Future<PdfInfo> inspect(PdfSource source) async {
    if (fail) throw Exception('damaged');
    return (pages: 12, thumbnail: null);
  }
}

void main() {
  late _Files files;
  late LocalMetadataStore metadata;
  late _Inspector inspector;
  late LibraryService service;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    files = _Files();
    metadata =
        LocalMetadataStore(await SharedPreferences.getInstance(), 'u1');
    inspector = _Inspector();
    service = LibraryService(
      metadata: metadata,
      files: files,
      inspector: inspector,
    );
  });

  PickedPdf source(String content, {String name = 'x.pdf'}) {
    final bytes = content.codeUnits;
    return PickedPdf(
      name: name,
      size: bytes.length,
      read: () => Stream.value(bytes),
    );
  }

  test('adds, remembers the page and deletes', () async {
    final added =
        await service.add(source('%PDF-1.7 test', name: 'Networks.PDF'));
    expect(added.title, 'Networks');
    expect(added.pageCount, 12);

    await service.recordPage(added, 7);
    final saved = (await metadata.watch().first).single;
    expect(saved.lastPage, 7);
    expect(saved.lastOpenedAt, isNotNull);

    await service.delete(added.id);
    expect(await metadata.watch().first, isEmpty);
    expect(files.pdfs, isEmpty);
  });

  test('rejects a file that is not a PDF', () async {
    await expectLater(
      service.add(source('hello')),
      throwsA(isA<LibraryFailure>()),
    );
    expect(files.pdfs, isEmpty);
  });

  test('cleans up when the PDF cannot be opened', () async {
    inspector.fail = true;
    await expectLater(
      service.add(source('%PDF-1.7')),
      throwsA(isA<LibraryFailure>()),
    );
    expect(files.pdfs, isEmpty);
    expect(await metadata.watch().first, isEmpty);
  });

  test('attaches the file to a document added on another device', () async {
    StudyDocument doc(int pages) => StudyDocument(
          id: 'remote',
          title: 'Remote',
          subject: '',
          pageCount: pages,
          sizeBytes: 8,
          createdAt: DateTime(2026),
        );
    await service.attach(doc(12), source('%PDF-1.7'));
    expect(files.pdfs.keys, ['remote']);

    files.pdfs.clear();
    await expectLater(
      service.attach(doc(30), source('%PDF-1.7')),
      throwsA(isA<LibraryFailure>()),
    );
    expect(files.pdfs, isEmpty);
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
