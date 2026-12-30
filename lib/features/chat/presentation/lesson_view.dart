import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';
import '../domain/models.dart';
import 'diagram_view.dart';

/// One exchange laid out as a page of lecture notes, not as chat bubbles:
/// the question is the heading, and page references sit in a margin.
class LessonView extends StatelessWidget {
  const LessonView({
    super.key,
    required this.number,
    required this.exchange,
    required this.onOpenPage,
  });

  final int number;
  final Exchange exchange;
  final void Function(int page) onOpenPage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final wide = MediaQuery.sizeOf(context).width >= 600;

    Widget chips(List<int> pages) => Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final page in pages)
              ActionChip(
                visualDensity: VisualDensity.compact,
                label: Text('p. $page'),
                tooltip: 'Open page $page',
                onPressed: () => onOpenPage(page),
              ),
          ],
        );

    Widget body(Segment s) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!s.fromDocument)
              Text(
                'BEYOND YOUR DOCUMENT',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.primary,
                  letterSpacing: 1.2,
                ),
              ),
            SelectableText(
              s.text,
              style: theme.textTheme.bodyLarge?.copyWith(
                height: 1.6,
                fontStyle: s.fromDocument ? null : FontStyle.italic,
              ),
            ),
            if (s.diagram.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: DiagramView(edges: s.diagram),
              ),
            if (s.quote != null)
              Padding(
                padding: const EdgeInsets.only(top: AppSpacing.sm),
                child: SelectableText(
                  '“${s.quote}”  (p. ${s.quotePage})',
                  style: theme.textTheme.bodyMedium
                      ?.copyWith(color: scheme.primary),
                ),
              ),
          ],
        );

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xl),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'LESSON $number · YOU ASKED',
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              letterSpacing: 1.2,
            ),
          ),
          Text(exchange.question, style: theme.textTheme.headlineSmall),
          Divider(color: scheme.primary, thickness: 2, height: AppSpacing.lg),
          for (final s in exchange.answer)
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.md),
              child: wide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(width: 88, child: chips(s.pages)),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: body(s)),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        body(s),
                        if (s.pages.isNotEmpty) chips(s.pages),
                      ],
                    ),
            ),
          if (exchange.note != null)
            Text(exchange.note!, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
