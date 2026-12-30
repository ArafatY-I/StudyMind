import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import '../../study/presentation/study_timer.dart';
import '../domain/library_ports.dart';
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
  late final Future<PdfSource?> _source = _open();
  // Captured while the widget is alive so dispose() can still save.
  LibraryService? _service;
  StudyDocument? _document;
  Timer? _debounce;
  int? _current;

  Future<PdfSource?> _open() async =>
      ref.read(fileStoreProvider)?.open(widget.id);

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

    return StudyTimer(
      documentId: widget.id,
      child: Scaffold(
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
      body: FutureBuilder<PdfSource?>(
        future: _source,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final page = (widget.page ?? document.lastPage)
              .clamp(1, document.pageCount < 1 ? 1 : document.pageCount);
          final params = PdfViewerParams(onPageChanged: _onPage);
          return switch (snapshot.data) {
            PdfFromFile(:final path) => PdfViewer.file(
                path,
                initialPageNumber: page,
                params: params,
              ),
            PdfFromBytes(:final bytes, :final name) => PdfViewer.data(
                bytes,
                sourceName: name,
                initialPageNumber: page,
                params: params,
              ),
            null => const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'This PDF is not stored here. Files do not sync between '
                    'devices yet; add it again from the Library.',
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          };
        },
      ),
    ),
    );
  }
}
