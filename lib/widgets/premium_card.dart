import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class PremiumCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final VoidCallback? onTap;
  final bool selected;

  const PremiumCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 8,
    this.onTap,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = radius > 8 ? 8.0 : radius;

    final content = AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(effectiveRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: selected
              ? [
                  AppColors.card2.withValues(alpha: 0.98),
                  AppColors.primary.withValues(alpha: 0.22),
                  AppColors.surface.withValues(alpha: 0.96),
                ]
              : [
                  AppColors.card.withValues(alpha: 0.94),
                  AppColors.surface.withValues(alpha: 0.98),
                ],
        ),
        border: Border.all(
          color: selected
              ? AppColors.primary3.withValues(alpha: 0.54)
              : Colors.white.withValues(alpha: 0.12),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: selected ? 0.46 : 0.34),
            blurRadius: selected ? 34 : 24,
            offset: const Offset(0, 16),
          ),
          if (selected)
            BoxShadow(
              color: AppColors.primary.withValues(alpha: 0.20),
              blurRadius: 30,
              offset: const Offset(0, 8),
            ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            right: -18,
            top: -24,
            child: IgnorePointer(
              child: Icon(
                Icons.auto_awesome,
                size: 86,
                color: AppColors.primary3.withValues(alpha: selected ? 0.035 : 0.018),
              ),
            ),
          ),
          child,
        ],
      ),
    );

    if (onTap == null) {
      return content;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(effectiveRadius),
        onTap: onTap,
        child: content,
      ),
    );
  }
}
