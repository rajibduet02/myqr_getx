import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/constants/attoqr_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_gradients.dart';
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
    this.centerTitle = false,
  });

  final Widget title;
  final List<Widget>? actions;
  final Widget? leading;
  final PreferredSizeWidget? bottom;
  final bool automaticallyImplyLeading;
  final bool showBackLabel;
  final bool centerTitle;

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
      centerTitle: centerTitle,
      actions: actions,
      leading: resolvedLeading,
      automaticallyImplyLeading: false,
      bottom: bottom,
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: AppColors.white,
      systemOverlayStyle: SystemUiOverlayStyle.light,
      flexibleSpace: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(gradient: AppGradients.brand),
          ),
          Positioned.fill(
            child: Opacity(
              opacity: 0.35,
              child: SvgPicture.asset(
                AttoQrAssets.headerGradient,
                fit: BoxFit.cover,
                alignment: Alignment.topCenter,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
