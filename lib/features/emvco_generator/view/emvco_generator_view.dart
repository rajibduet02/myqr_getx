import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/attoqr_assets.dart';
import '../../../core/routes/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_styles.dart';
import '../../../shared/widgets/app_content_sheet.dart';
import '../../../shared/widgets/app_nav_tabs.dart';
import '../../../shared/widgets/attoqr_icon.dart';
import '../../../shared/widgets/glass_app_bar.dart';
import '../../../shared/widgets/glass_scaffold.dart';
import '../../client_qr/view/client_qr_view.dart';
import '../../institution_management/view/add_institution_bottom_sheet.dart';
import '../../merchant_qr/view/merchant_qr_view.dart';
import '../controller/emvco_generator_controller.dart';
import 'generate_keys_bottom_sheet.dart';

class EmvcoGeneratorView extends GetView<EmvcoGeneratorController> {
  const EmvcoGeneratorView({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(EmvcoGeneratorController());

    return DefaultTabController(
      length: 2,
      child: Builder(
        builder: (context) {
          final tabController = DefaultTabController.of(context);
          return GlassScaffold(
            appBar: GlassAppBar.build(
              title: const Text('AttoQR', style: AppStyles.appBarText),
              bottom: AppNavTabs(
                controller: tabController,
                items: const [
                  AppNavTabItem(
                    label: 'Merchant QR',
                    iconName: AttoQrAssets.merchant,
                  ),
                  AppNavTabItem(
                    label: 'Client QR',
                    iconName: AttoQrAssets.client,
                  ),
                ],
              ),
              actions: [
                PopupMenuButton<String>(
                  tooltip: 'More options',
                  icon: const AttoQrIcon(
                    AttoQrAssets.menu,
                    tone: AttoQrIconTone.white,
                  ),
                  onSelected: (value) {
                    if (value == 'generate_keys') {
                      showGenerateKeysBottomSheet(context);
                    } else if (value == 'generate_crc') {
                      Get.toNamed(AppRoutes.generateCrc);
                    } else if (value == 'add_institution') {
                      showAddInstitutionBottomSheet(context);
                    }
                  },
                  itemBuilder: (context) => [
                    if (kDebugMode)
                      PopupMenuItem(
                        child: Obx(
                          () => Row(
                            children: [
                              Checkbox(
                                value: controller.disableValidationObs.value,
                                onChanged: controller.toggleValidation,
                              ),
                              GestureDetector(
                                onTap: () => controller.toggleValidation(
                                  !controller.disableValidationObs.value,
                                ),
                                child: const Padding(
                                  padding: EdgeInsets.fromLTRB(10, 0, 10, 0),
                                  child: Text(
                                    'Disable Validation',
                                    style: AppStyles.normalText,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const PopupMenuItem<String>(
                      value: 'generate_keys',
                      child: Text('Generate Keys', style: AppStyles.normalText),
                    ),
                    const PopupMenuItem<String>(
                      value: 'generate_crc',
                      child: Text('Generate CRC', style: AppStyles.normalText),
                    ),
                    const PopupMenuItem<String>(
                      value: 'add_institution',
                      child: Text('Add Institution', style: AppStyles.normalText),
                    ),
                  ],
                ),
              ],
            ),
            body: ColoredBox(
              color: AppColors.primary,
              child: AppContentSheet(
                child: TabBarView(
                  controller: tabController,
                  children: const [
                    MerchantQrView(),
                    ClientQrView(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
