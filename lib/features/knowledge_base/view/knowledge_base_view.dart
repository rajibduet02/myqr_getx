import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/attoqr_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_styles.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/theme/glass_theme.dart';
import '../../../shared/widgets/attoqr_icon.dart';
import '../../../shared/widgets/card_component.dart';
import '../../../shared/widgets/glass_container.dart';
import '../controller/knowledge_base_controller.dart';

class KnowledgeBaseView extends StatelessWidget {
  const KnowledgeBaseView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(KnowledgeBaseController());

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.md,
            AppSpacing.screenPadding,
            0,
          ),
          child: GlassContainer(
            strong: true,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            borderRadius: GlassTheme.borderRadiusSmall,
            child: TextField(
              controller: controller.searchController,
              cursorColor: AppColors.primary,
              style: AppStyles.normalText,
              decoration: GlassTheme.searchDecoration(
                labelText: 'Search Fields',
                prefixIcon: const Padding(
                  padding: EdgeInsets.all(12),
                  child: AttoQrIcon(
                    AttoQrAssets.search,
                    tone: AttoQrIconTone.orange,
                  ),
                ),
                suffixIcon: controller.searchController.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        icon: const AttoQrIcon(
                          AttoQrAssets.close,
                          tone: AttoQrIconTone.orange,
                        ),
                        onPressed: controller.clearSearch,
                      )
                    : const SizedBox(width: 48, height: 48),
              ),
              onChanged: controller.searchList,
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.screenPadding),
            child: GlassContainer(
              strong: true,
              padding: const EdgeInsets.all(4),
              child: Obx(
                () {
                  if (controller.fieldDetails.isEmpty) {
                    return Center(
                      child: Text(
                        'No matching EMVCo fields found.',
                        style: AppTypography.bodySmall,
                        textAlign: TextAlign.center,
                      ),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: controller.fieldDetails.length,
                    itemBuilder: (context, index) {
                      final field = controller.fieldDetails[index];
                      return CardComponent(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${field.Id} - ${field.Name.toUpperCase()}',
                              style: AppStyles.mediumText,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 12,
                              runSpacing: 4,
                              children: [
                                Text(
                                  'Format: ${field.Format}',
                                  style: AppStyles.secondaryText,
                                ),
                                Text(
                                  'Length: ${field.Length}',
                                  style: AppStyles.secondaryText,
                                ),
                                Text(
                                  'Presence: ${field.Presence}',
                                  style: AppStyles.secondaryText,
                                ),
                              ],
                            ),
                            const Divider(height: 24),
                            Text(
                              'Field Description: ${field.Comments}',
                              style: AppStyles.normalText,
                            ),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
