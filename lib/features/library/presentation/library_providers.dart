import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_controller.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../chat/data/hive_chat_store.dart';
import '../../study/presentation/study_providers.dart';
import '../data/local_metadata_store.dart';
import '../data/pdfrx_inspector.dart';
import '../data/platform_file_store_io.dart'
    if (dart.library.js_interop) '../data/platform_file_store_web.dart';
import '../domain/library_ports.dart';
import '../domain/library_service.dart';
import '../domain/study_document.dart';

/// Overridden in main() when Firebase is configured.
final metadataStoreFactoryProvider =
    Provider<MetadataStore Function(String userId)>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  return (userId) => LocalMetadataStore(prefs, userId);
});

final _userIdProvider = Provider<String?>(
  (ref) => ref.watch(authStateProvider.select((auth) => auth.value?.id)),
);

final fileStoreProvider = Provider<DocumentFileStore?>((ref) {
  final userId = ref.watch(_userIdProvider);
  return userId == null ? null : createFileStore(userId);
});

final libraryServiceProvider = Provider<LibraryService?>((ref) {
  final userId = ref.watch(_userIdProvider);
  final files = ref.watch(fileStoreProvider);
  if (userId == null || files == null) return null;
  return LibraryService(
    metadata: ref.watch(metadataStoreFactoryProvider)(userId),
    files: files,
    inspector: PdfrxInspector(),
    onDelete: (id) async {
      await HiveChatStore(userId).remove(id);
      await ref.read(studyProvider.notifier).removeDocument(id);
    },
  );
});

final documentsProvider = StreamProvider<List<StudyDocument>>((ref) {
  final service = ref.watch(libraryServiceProvider);
  return service == null ? Stream.value(const []) : service.metadata.watch();
});

/// Null when there is no thumbnail on this device.
final thumbnailProvider =
    FutureProvider.family<Uint8List?, String>((ref, id) async {
  return ref.watch(fileStoreProvider)?.readThumbnail(id);
});
