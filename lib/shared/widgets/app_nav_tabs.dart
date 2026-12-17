import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_typography.dart';
import 'attoqr_icon.dart';

class AppNavTabItem {
  const AppNavTabItem({
    required this.label,
    required this.iconName,
  });

  final String label;
  final String iconName;
}

class AppNavTabs extends StatelessWidget implements PreferredSizeWidget {
  const AppNavTabs({
    super.key,
    required this.controller,
    required this.items,
    this.onTap,
  });

  final TabController controller;
  final List<AppNavTabItem> items;
  final ValueChanged<int>? onTap;

  static const double _pillHeight = 44;

  @override
  Size get preferredSize => const Size.fromHeight(72);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const SizedBox(width: 8),
                    Expanded(
                      child: _NavTabPill(
                        selected: controller.index == i,
                        label: items[i].label,
                        iconName: items[i].iconName,
                        onTap: () {
                          controller.animateTo(i);
                          onTap?.call(i);
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 3,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final tabWidth = constraints.maxWidth / items.length;
                  return Stack(
                    children: [
                      Positioned(
                        left: (tabWidth * controller.index) + (tabWidth - 40) / 2,
                        width: 40,
                        child: Container(
                          height: 3,
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class _NavTabPill extends StatelessWidget {
  const _NavTabPill({
    required this.selected,
    required this.label,
    required this.iconName,
    required this.onTap,
  });

  final bool selected;
  final String label;
  final String iconName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          height: AppNavTabs._pillHeight,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          decoration: BoxDecoration(
            color: selected ? AppColors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AttoQrIcon(
                iconName,
                tone: selected ? AttoQrIconTone.orange : AttoQrIconTone.white,
                size: 20,
                color: selected
                    ? AppColors.primary
                    : AppColors.white.withValues(alpha: 0.85),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption.copyWith(
                    color: selected
                        ? AppColors.primary
                        : AppColors.white.withValues(alpha: 0.9),
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
