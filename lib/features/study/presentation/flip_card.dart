import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/theme/app_tokens.dart';

/// A card that turns over around its vertical axis.
class FlipCard extends StatelessWidget {
  const FlipCard({
    super.key,
    required this.front,
    required this.back,
    required this.showBack,
    required this.onTap,
  });

  final String front;
  final String back;
  final bool showBack;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget face(String text, {required bool isBack}) => Container(
          width: double.infinity,
          height: 280,
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            gradient: isBack ? null : AppColors.brandGradient,
            color: isBack ? theme.colorScheme.surfaceContainerHighest : null,
            borderRadius: BorderRadius.circular(AppRadius.card),
          ),
          child: Center(
            child: SingleChildScrollView(
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge
                    ?.copyWith(color: isBack ? null : Colors.white),
              ),
            ),
          ),
        );

    return GestureDetector(
      onTap: onTap,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: showBack ? 1.0 : 0.0),
        duration: const Duration(milliseconds: 350),
        builder: (context, value, _) {
          final turned = value > 0.5;
          return Transform(
            alignment: Alignment.center,
            // The second half is counter-rotated so text is not mirrored.
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(math.pi * (turned ? value - 1 : value)),
            child: turned
                ? face(back, isBack: true)
                : face(front, isBack: false),
          );
        },
      ),
    );
  }
}
