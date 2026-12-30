import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:studymind/features/library/data/hive_file_store.dart';
import 'package:studymind/features/library/domain/library_ports.dart';

void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('studymind_hive');
    Hive.init(root.path);
  });

  tearDown(() async {
    await Hive.close();
    await root.delete(recursive: true);
  });

  test('stores, reopens and removes a PDF', () async {
    final store = HiveFileStore('u1');
    await store.importPdf(
      'a',
      PickedPdf(
        name: 'a.pdf',
        size: 4,
        read: () => Stream.fromIterable([
          [1, 2],
          [3, 4],
        ]),
      ),
    );
    await store.saveThumbnail('a', Uint8List.fromList([9]));
    await Hive.close();

    final source = await store.open('a');
    expect((source! as PdfFromBytes).bytes, [1, 2, 3, 4]);
    expect(await store.readThumbnail('a'), [9]);

    await store.remove('a');
    expect(await store.open('a'), isNull);
    expect(await store.readThumbnail('a'), isNull);
  });
}
