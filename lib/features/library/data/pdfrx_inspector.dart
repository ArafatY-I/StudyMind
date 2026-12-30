import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:pdfrx/pdfrx.dart';

import '../domain/library_ports.dart';

class PdfrxInspector implements PdfInspector {
  @override
  Future<PdfInfo> inspect(PdfSource source) async {
    final document = await switch (source) {
      PdfFromFile(:final path) => PdfDocument.openFile(path),
      PdfFromBytes(:final bytes, :final name) =>
        PdfDocument.openData(bytes, sourceName: name),
    };
    try {
      Uint8List? thumbnail;
      try {
        thumbnail = await _thumbnail(document.pages.first);
      } catch (_) {
        // A missing thumbnail is not a reason to reject the document.
      }
      return (pages: document.pages.length, thumbnail: thumbnail);
    } finally {
      await document.dispose();
    }
  }

  Future<Uint8List?> _thumbnail(PdfPage page) async {
    const width = 240.0;
    final rendered = await page.render(
      fullWidth: width,
      fullHeight: width * page.height / page.width,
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
  }
}
