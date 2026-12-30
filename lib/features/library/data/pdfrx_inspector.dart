import 'dart:io';
import 'dart:ui' as ui;

import 'package:pdfrx/pdfrx.dart';

import '../domain/library_ports.dart';

class PdfrxInspector implements PdfInspector {
  @override
  Future<int> inspect(String pdfPath, String thumbnailPath) async {
    final document = await PdfDocument.openFile(pdfPath);
    try {
      final count = document.pages.length;
      try {
        await _thumbnail(document.pages.first, thumbnailPath);
      } catch (_) {
        // A missing thumbnail is not a reason to reject the document.
      }
      return count;
    } finally {
      await document.dispose();
    }
  }

  Future<void> _thumbnail(PdfPage page, String path) async {
    const width = 240.0;
    final rendered = await page.render(
      fullWidth: width,
      fullHeight: width * page.height / page.width,
    );
    if (rendered == null) return;
    try {
      final image = await rendered.createImage();
      try {
        final png = await image.toByteData(format: ui.ImageByteFormat.png);
        if (png != null) {
          await File(path).writeAsBytes(png.buffer.asUint8List());
        }
      } finally {
        image.dispose();
      }
    } finally {
      rendered.dispose();
    }
  }
}
