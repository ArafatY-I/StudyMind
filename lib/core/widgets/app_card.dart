import 'package:flutter/material.dart';

import '../theme/app_tokens.dart';

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.gradient,
    this.padding = const EdgeInsets.all(AppSpacing.lg),
  });

  final Widget child;
  final Gradient? gradient;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: gradient == null ? scheme.surfaceContainer : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: gradient == null
            ? Border.all(color: scheme.outlineVariant)
            : null,
      ),
      child: child,
    );
  }
}
