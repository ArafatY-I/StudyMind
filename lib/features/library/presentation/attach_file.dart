import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../domain/library_ports.dart';
import '../domain/study_document.dart';
import 'library_providers.dart';

/// Whether the PDF itself is on this device.
final _hasFileProvider =
    FutureProvider.autoDispose.family<bool, String>((ref, id) async {
  final files = ref.watch(fileStoreProvider);
  return files != null && await files.open(id) != null;
});

/// Shown only when the file is missing here.
class AttachFileCard extends ConsumerWidget {
  const AttachFileCard({super.key, required this.document});

  final StudyDocument document;

  Future<void> _attach(BuildContext context, WidgetRef ref) async {
    final service = ref.read(libraryServiceProvider);
    if (service == null) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picked = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (picked == null) return;
      await service.attach(
        document,
        PickedPdf(
          name: picked.name,
          size: await picked.length() ?? 0,
          path: picked.path,
          read: picked.readAsByteStream,
        ),
      );
      if (!context.mounted) return;
      ref.invalidate(_hasFileProvider(document.id));
      ref.invalidate(thumbnailProvider(document.id));
    } on LibraryFailure catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not add that file.')),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(_hasFileProvider(document.id)).value != false) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: AppCard(
        child: Column(
          children: [
            const Text(
              'The PDF file is not on this device. Choose the same file to '
              'read it and ask questions here.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.sm),
            FilledButton.icon(
              icon: const Icon(Icons.attach_file_rounded),
              label: const Text('Choose the PDF'),
              onPressed: () => _attach(context, ref),
            ),
          ],
        ),
      ),
    );
  }
}
