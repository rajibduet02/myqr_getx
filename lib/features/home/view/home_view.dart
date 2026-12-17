import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/constants/attoqr_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_styles.dart';
import '../../../shared/widgets/app_content_sheet.dart';
import '../../../shared/widgets/app_nav_tabs.dart';
import '../../../shared/widgets/glass_app_bar.dart';
import '../../../shared/widgets/glass_scaffold.dart';
import '../../generate/view/generate_view.dart';
import '../../knowledge_base/view/knowledge_base_view.dart';
import '../../scan/controller/scan_controller.dart';
import '../../scan/view/scan_view.dart';
import '../../scan/widgets/scan_glass_options_menu.dart';
import '../controller/home_controller.dart';
import 'privacy_menu_button.dart';

class HomeView extends GetView<HomeController> {
  const HomeView({super.key});

  @override
  Widget build(BuildContext context) {
    return const _HomeTabScaffold();
  }
}

class _HomeTabScaffold extends StatefulWidget {
  const _HomeTabScaffold();

  @override
  State<_HomeTabScaffold> createState() => _HomeTabScaffoldState();
}

class _HomeTabScaffoldState extends State<_HomeTabScaffold>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scanController = Get.find<ScanController>();

    return GlassScaffold(
      appBar: GlassAppBar.build(
        title: const Text('AttoQR', style: AppStyles.appBarText),
        automaticallyImplyLeading: false,
        actions: [
          const PrivacyMenuButton(),
          AnimatedBuilder(
            animation: _tabController,
            builder: (context, _) {
              if (_tabController.index != 0) {
                return const SizedBox.shrink();
              }

              return ScanGlassOptionsMenu(controller: scanController);
            },
          ),
        ],
        bottom: AppNavTabs(
          controller: _tabController,
          items: const [
            AppNavTabItem(label: 'Scan', iconName: AttoQrAssets.scan),
            AppNavTabItem(label: 'Generate', iconName: AttoQrAssets.generate),
            AppNavTabItem(
              label: 'Knowledge Base',
              iconName: AttoQrAssets.knowledgeBase,
            ),
          ],
        ),
      ),
      body: ColoredBox(
        // Match the lower header orange so rounded sheet corners blend cleanly.
        color: AppColors.primary,
        child: AppContentSheet(
          child: TabBarView(
            controller: _tabController,
            children: const [
              ScanView(),
              GenerateView(),
              KnowledgeBaseView(),
            ],
          ),
        ),
      ),
    );
  }
}
