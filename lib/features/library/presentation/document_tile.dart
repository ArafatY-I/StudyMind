import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_card.dart';
import '../domain/study_document.dart';
import 'library_providers.dart';

String formatDate(DateTime date) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

class DocumentThumbnail extends ConsumerWidget {
  const DocumentThumbnail({super.key, required this.id, this.width = 56});

  final String id;
  final double width;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = ref.watch(thumbnailProvider(id)).value;
    const fallback = DecoratedBox(
      decoration: BoxDecoration(gradient: AppColors.brandGradient),
      child: Icon(Icons.picture_as_pdf_rounded, color: Colors.white),
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: width,
        height: width * 1.35,
        child: file == null
            ? fallback
            : Image.file(
                file,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => fallback,
              ),
      ),
    );
  }
}

class DocumentTile extends StatelessWidget {
  const DocumentTile({super.key, required this.document, this.trailing});

  final StudyDocument document;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final d = document;
    final muted = theme.textTheme.bodySmall
        ?.copyWith(color: theme.colorScheme.onSurfaceVariant);
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.card),
      onTap: () => context.push('/document/${d.id}'),
      child: AppCard(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            DocumentThumbnail(id: d.id),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    d.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  if (d.subject.isNotEmpty)
                    Text(
                      d.subject,
                      style: theme.textTheme.labelMedium
                          ?.copyWith(color: theme.colorScheme.primary),
                    ),
                  Text(
                    '${d.pageCount} pages · ${formatDate(d.createdAt)}',
                    style: muted,
                  ),
                  if (d.lastOpenedAt != null)
                    Text('Left off at page ${d.lastPage}', style: muted),
                ],
              ),
            ),
            ?trailing,
          ],
        ),
      ),
    );
  }
}
