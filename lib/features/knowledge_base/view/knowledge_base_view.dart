import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/attoqr_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';
import '../../../shared/models/emv_spec.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_icon_container.dart';
import '../../../shared/widgets/app_search_field.dart';
import '../../../shared/widgets/attoqr_icon.dart';
import '../controller/knowledge_base_controller.dart';

class KnowledgeBaseView extends StatelessWidget {
  const KnowledgeBaseView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(KnowledgeBaseController());

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenPadding,
            AppSpacing.lg,
            AppSpacing.screenPadding,
            AppSpacing.sm,
          ),
          child: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller.searchController,
            builder: (context, value, _) {
              return AppSearchField(
                controller: controller.searchController,
                hintText: 'Search Fields',
                onChanged: controller.searchList,
              );
            },
          ),
        ),
        Expanded(
          child: Obx(
            () {
              if (controller.fieldDetails.isEmpty) {
                return const AppEmptyState(
                  title: 'No matching fields',
                  message: 'Try a different search term for EMVCo field specs.',
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.screenPadding,
                  AppSpacing.sm,
                  AppSpacing.screenPadding,
                  AppSpacing.xxl,
                ),
                itemCount: controller.fieldDetails.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  return _KnowledgeFieldCard(
                    field: controller.fieldDetails[index],
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _KnowledgeFieldCard extends StatelessWidget {
  const _KnowledgeFieldCard({required this.field});

  final EMVSpec field;

  String get _title {
    final name = field.Name.trim();
    if (name.isEmpty) {
      return field.Id;
    }
    return '${field.Id} – ${_toTitleCase(name)}';
  }

  String get _descriptionBody {
    final comments = field.Comments.trim();
    if (comments.isEmpty) {
      return 'No description available.';
    }
    return comments;
  }

  static String _toTitleCase(String value) {
    return value
        .toLowerCase()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .map((part) => '${part[0].toUpperCase()}${part.substring(1)}')
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppIconContainer(
                size: 44,
                padding: EdgeInsets.all(10),
                child: AttoQrIcon(
                  AttoQrAssets.paymentCard,
                  tone: AttoQrIconTone.orange,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _title,
                      style: AppTypography.titleSmall.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _MetaChipRow(
                      format: field.Format,
                      length: field.Length,
                      presence: field.Presence,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 14),
          Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: 'Field Description : ',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextSpan(
                  text: _descriptionBody,
                  style: AppTypography.body.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaChipRow extends StatelessWidget {
  const _MetaChipRow({
    required this.format,
    required this.length,
    required this.presence,
  });

  final String format;
  final String length;
  final String presence;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.metaChip,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Wrap(
        spacing: 14,
        runSpacing: 4,
        children: [
          _MetaItem(label: 'Format', value: format),
          _MetaItem(label: 'Length', value: length),
          _MetaItem(label: 'Presence', value: presence),
        ],
      ),
    );
  }
}

class _MetaItem extends StatelessWidget {
  const _MetaItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(
        children: [
          TextSpan(
            text: '$label: ',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          TextSpan(
            text: value,
            style: AppTypography.caption.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
