import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import '../domain/library_service.dart';
import '../domain/study_document.dart';
import 'library_providers.dart';

/// Shows a PDF. [page] opens a specific page (used by citations later);
/// otherwise reading resumes where it stopped.
class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({super.key, required this.id, this.page});

  final String id;
  final int? page;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> {
  late final Future<String?> _path = _findFile();
  // Captured while the widget is alive so dispose() can still save.
  LibraryService? _service;
  StudyDocument? _document;
  Timer? _debounce;
  int? _current;

  Future<String?> _findFile() async {
    final files = ref.read(fileStoreProvider);
    if (files == null || !await files.hasPdf(widget.id)) return null;
    return files.pdfPath(widget.id);
  }

  void _onPage(int? page) {
    if (page == null || page == _current) return;
    setState(() => _current = page);
    _debounce?.cancel();
    _debounce = Timer(const Duration(seconds: 1), _save);
  }

  void _save() {
    final service = _service;
    final document = _document;
    final page = _current;
    if (service == null || document == null || page == null) return;
    // Losing a bookmark is not worth interrupting reading for.
    unawaited(service.recordPage(document, page).catchError((Object _) {}));
  }

  @override
  void dispose() {
    if (_debounce?.isActive ?? false) {
      _debounce!.cancel();
      _save();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _service = ref.watch(libraryServiceProvider);
    final documents = ref.watch(documentsProvider);
    _document = documents.value?.where((d) => d.id == widget.id).firstOrNull;
    final document = _document;

    if (document == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: documents.isLoading
              ? const CircularProgressIndicator()
              : const Text('This document is no longer available.'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(document.title, overflow: TextOverflow.ellipsis),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                '${_current ?? widget.page ?? document.lastPage}'
                ' / ${document.pageCount}',
              ),
            ),
          ),
        ],
      ),
      body: FutureBuilder<String?>(
        future: _path,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final path = snapshot.data;
          if (path == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'This PDF is not on this phone. Files do not sync between '
                  'devices yet; add it again from the Library.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return PdfViewer.file(
            path,
            initialPageNumber: (widget.page ?? document.lastPage)
                .clamp(1, document.pageCount < 1 ? 1 : document.pageCount),
            params: PdfViewerParams(onPageChanged: _onPage),
          );
        },
      ),
    );
  }
}
