import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/constants/attoqr_assets.dart';
import '../../../core/constants/privacy_policy_config.dart';
import '../../../core/services/consent_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_styles.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/attoqr_icon.dart';

class PrivacyMenuButton extends StatelessWidget {
  const PrivacyMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Privacy',
      onPressed: () => _showPrivacyDialog(context),
      icon: const AttoQrIcon(
        AttoQrAssets.shieldInfo,
        size: AppSpacing.iconSize,
        tone: AttoQrIconTone.white,
      ),
    );
  }
}

Future<void> _showPrivacyDialog(BuildContext context) async {
  final consent = Get.isRegistered<ConsentService>()
      ? Get.find<ConsentService>()
      : null;
  final policyUri = PrivacyPolicyConfig.launchUri;
  final showPrivacyOptions =
      consent != null && consent.privacyOptionsRequired;

  if (!context.mounted) {
    return;
  }

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return AlertDialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        contentPadding: EdgeInsets.zero,
        insetPadding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        content: AppCard(
          showShadow: true,
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: AttoQrIcon(
                  AttoQrAssets.shieldCheck,
                  size: 40,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Privacy',
                style: AppStyles.mediumText.copyWith(fontSize: 20),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'Choose what you want to review.',
                style: AppStyles.formTextStyle.copyWith(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              if (showPrivacyOptions) ...[
                _PrivacyChoice(
                  icon: Icons.tune_outlined,
                  title: 'Ad choices',
                  subtitle: 'Review or change consent for personalized ads.',
                  onTap: () async {
                    Navigator.of(dialogContext).pop();
                    await consent.showPrivacyOptionsForm();
                  },
                ),
                const SizedBox(height: 10),
              ],
              if (policyUri != null)
                _PrivacyChoice(
                  icon: Icons.article_outlined,
                  title: 'Privacy policy',
                  subtitle: 'Read how AttoQR handles your information.',
                  opensExternally: true,
                  onTap: () async {
                    Navigator.of(dialogContext).pop();
                    await _openPrivacyPolicy(policyUri);
                  },
                )
              else
                Text(
                  'Privacy policy URL has not been configured yet.',
                  style: AppStyles.formTextStyle.copyWith(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                    height: 1.35,
                  ),
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  backgroundColor: AppColors.inputBackground,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.buttonRadius),
                  ),
                ),
                child: Text(
                  'Close',
                  style: AppStyles.formTextStyle.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _PrivacyChoice extends StatelessWidget {
  const _PrivacyChoice({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.opensExternally = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool opensExternally;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppSpacing.inputRadius);

    return Material(
      color: AppColors.iconContainer,
      borderRadius: radius,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(AppSpacing.iconContainerRadius),
                ),
                child: Icon(icon, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppStyles.formTextStyle.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: AppStyles.formTextStyle.copyWith(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                opensExternally ? Icons.open_in_new : Icons.chevron_right,
                size: opensExternally ? 18 : 22,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> _openPrivacyPolicy(Uri uri) async {
  try {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened) {
      return;
    }
  } catch (_) {
    // A missing handler should not crash the privacy screen.
  }
}