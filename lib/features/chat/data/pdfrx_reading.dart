import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:pdfrx/pdfrx.dart';

import '../../library/domain/library_ports.dart';
import '../domain/models.dart';
import '../domain/ports.dart';

class PdfrxReading implements PdfReading {
  Future<PdfDocument> _open(PdfSource source) => switch (source) {
        PdfFromFile(:final path) => PdfDocument.openFile(path),
        PdfFromBytes(:final bytes, :final name) =>
          PdfDocument.openData(bytes, sourceName: 'read:$name'),
      };

  @override
  Future<({List<String> pages, List<Chapter> chapters})> read(
    PdfSource source,
  ) async {
    final document = await _open(source);
    try {
      final pages = <String>[];
      for (final page in document.pages) {
        pages.add((await page.loadText())?.fullText ?? '');
      }
      final chapters = <Chapter>[];
      void walk(List<PdfOutlineNode> nodes, int depth) {
        for (final node in nodes) {
          final dest = node.dest;
          if (dest != null) chapters.add(Chapter(node.title, dest.pageNumber, depth));
          // Chapters sometimes sit one level under "Part" headings.
          if (depth == 0) walk(node.children, 1);
        }
      }

      try {
        walk(await document.loadOutline(), 0);
      } catch (_) {
        // No usable outline: "chapter 3" falls back to text search.
      }
      return (pages: pages, chapters: chapters);
    } finally {
      await document.dispose();
    }
  }

  @override
  Future<Uint8List?> pageImage(PdfSource source, int page) async {
    final document = await _open(source);
    try {
      if (page < 1 || page > document.pages.length) return null;
      final target = document.pages[page - 1];
      final scale = 1200 / max(target.width, target.height);
      final rendered = await target.render(
        fullWidth: target.width * scale,
        fullHeight: target.height * scale,
        backgroundColor: 0xffffffff,
      );
      if (rendered == null) return null;
      try {
        final image = await rendered.createImage();
        try {
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          return png?.buffer.asUint8List();
        } finally {
          image.dispose();
        }
      } finally {
        rendered.dispose();
      }
    } finally {
      await document.dispose();
    }
  }
}
