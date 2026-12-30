import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/theme_controller.dart';
import '../../auth/presentation/auth_providers.dart';
import '../data/device_file_store.dart';
import '../data/local_metadata_store.dart';
import '../data/pdfrx_inspector.dart';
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
  return userId == null ? null : DeviceFileStore(userId);
});

final libraryServiceProvider = Provider<LibraryService?>((ref) {
  final userId = ref.watch(_userIdProvider);
  final files = ref.watch(fileStoreProvider);
  if (userId == null || files == null) return null;
  return LibraryService(
    metadata: ref.watch(metadataStoreFactoryProvider)(userId),
    files: files,
    inspector: PdfrxInspector(),
  );
});

final documentsProvider = StreamProvider<List<StudyDocument>>((ref) {
  final service = ref.watch(libraryServiceProvider);
  return service == null ? Stream.value(const []) : service.metadata.watch();
});

/// Null when there is no thumbnail on this device.
final thumbnailProvider = FutureProvider.family<File?, String>((ref, id) async {
  final files = ref.watch(fileStoreProvider);
  if (files == null) return null;
  final file = File(await files.thumbnailPath(id));
  return await file.exists() ? file : null;
});
