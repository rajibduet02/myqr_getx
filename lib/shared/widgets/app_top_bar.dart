import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/attoqr_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_gradients.dart';
import '../../core/theme/app_shadows.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_typography.dart';
import 'attoqr_icon.dart';

class AppTopBar extends StatelessWidget implements PreferredSizeWidget {
  const AppTopBar({
    super.key,
    required this.title,
    this.actions,
    this.leading,
    this.bottom,
    this.automaticallyImplyLeading = true,
    this.showBackLabel = false,
  });

  final Widget title;
  final List<Widget>? actions;
  final Widget? leading;
  final PreferredSizeWidget? bottom;
  final bool automaticallyImplyLeading;
  final bool showBackLabel;

  @override
  Size get preferredSize {
    final bottomHeight = bottom?.preferredSize.height ?? 0;
    return Size.fromHeight(AppSpacing.appBarHeight + bottomHeight);
  }

  @override
  Widget build(BuildContext context) {
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    Widget? resolvedLeading = leading;
    if (resolvedLeading == null && automaticallyImplyLeading && canPop) {
      resolvedLeading = showBackLabel
          ? TextButton.icon(
              onPressed: () => Navigator.maybePop(context),
              icon: const AttoQrIcon(
                AttoQrAssets.back,
                tone: AttoQrIconTone.white,
                size: 20,
              ),
              label: Text(
                'Back',
                style: AppTypography.bodyMedium.copyWith(color: AppColors.white),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.white,
                minimumSize: const Size(48, 48),
              ),
            )
          : IconButton(
              tooltip: 'Back',
              onPressed: () => Navigator.maybePop(context),
              icon: const AttoQrIcon(
                AttoQrAssets.back,
                tone: AttoQrIconTone.white,
              ),
            );
    }

    return AppBar(
      title: DefaultTextStyle.merge(
        style: AppTypography.appBar,
        child: title,
      ),
      actions: actions,
      leading: resolvedLeading,
      automaticallyImplyLeading: false,
      bottom: bottom,
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: AppGradients.brand,
          boxShadow: AppShadows.appBar,
        ),
      ),
    );
  }
}
