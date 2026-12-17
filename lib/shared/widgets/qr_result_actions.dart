import 'package:flutter/material.dart';

import '../../core/constants/attoqr_assets.dart';
import '../../core/theme/app_spacing.dart';
import 'app_gradient_button.dart';
import 'app_secondary_button.dart';
import 'attoqr_icon.dart';

class QrResultActions extends StatelessWidget {
  const QrResultActions({
    super.key,
    this.onShare,
    this.onCopy,
    this.onDownload,
    this.onRefresh,
    this.shareLabel = 'Share',
    this.copyLabel = 'Copy',
    this.primaryIsShare = true,
    this.loading = false,
  });

  final VoidCallback? onShare;
  final VoidCallback? onCopy;
  final VoidCallback? onDownload;
  final VoidCallback? onRefresh;
  final String shareLabel;
  final String copyLabel;
  final bool primaryIsShare;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final primary = primaryIsShare
        ? AppGradientButton(
            label: shareLabel,
            loading: loading,
            onPressed: onShare,
            icon: const AttoQrIcon(
              AttoQrAssets.share,
              tone: AttoQrIconTone.white,
            ),
          )
        : AppGradientButton(
            label: copyLabel,
            loading: loading,
            onPressed: onCopy,
            icon: const AttoQrIcon(
              AttoQrAssets.copy,
              tone: AttoQrIconTone.white,
            ),
          );

    final secondaryActions = <Widget>[
      if (primaryIsShare && onCopy != null)
        Expanded(
          child: AppSecondaryButton(
            label: copyLabel,
            onPressed: onCopy,
            icon: const AttoQrIcon(AttoQrAssets.copy, tone: AttoQrIconTone.navy),
          ),
        ),
      if (!primaryIsShare && onShare != null)
        Expanded(
          child: AppSecondaryButton(
            label: shareLabel,
            onPressed: onShare,
            icon: const AttoQrIcon(AttoQrAssets.share, tone: AttoQrIconTone.navy),
          ),
        ),
      if (onDownload != null) ...[
        if (onCopy != null || onShare != null) const SizedBox(width: 12),
        Expanded(
          child: AppSecondaryButton(
            label: 'Save',
            onPressed: onDownload,
            icon: const AttoQrIcon(
              AttoQrAssets.download,
              tone: AttoQrIconTone.navy,
            ),
          ),
        ),
      ],
      if (onRefresh != null) ...[
        const SizedBox(width: 12),
        Expanded(
          child: AppSecondaryButton(
            label: 'Retry',
            onPressed: onRefresh,
            icon: const AttoQrIcon(
              AttoQrAssets.refresh,
              tone: AttoQrIconTone.navy,
            ),
          ),
        ),
      ],
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        primary,
        if (secondaryActions.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.md),
          Row(children: secondaryActions),
        ],
      ],
    );
  }
}
