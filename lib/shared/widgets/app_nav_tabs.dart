import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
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

  @override
  Size get preferredSize => const Size.fromHeight(AppSpacing.tabBarHeight);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        return TabBar(
          controller: controller,
          onTap: onTap,
          indicatorColor: AppColors.white,
          indicatorWeight: 3,
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          tabs: [
            for (var i = 0; i < items.length; i++)
              Tab(
                height: AppSpacing.tabBarHeight - 8,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    AttoQrIcon(
                      items[i].iconName,
                      tone: AttoQrIconTone.white,
                      size: 22,
                      color: controller.index == i
                          ? AppColors.white
                          : AppColors.white.withValues(alpha: 0.7),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      items[i].label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: controller.index == i
                            ? AppColors.white
                            : AppColors.white.withValues(alpha: 0.72),
                        fontWeight: controller.index == i
                            ? FontWeight.w600
                            : FontWeight.w500,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}
