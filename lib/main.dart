import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'core/routes/app_pages.dart';
import 'core/services/ad_service.dart';
import 'core/services/consent_service.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'features/home/binding/home_binding.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(firebaseBackgroundHandler);
  await NotificationService().init();

  final consent = ConsentService();
  await consent.initialize();
  Get.put<ConsentService>(consent, permanent: true);
  final ads = AdService();
  Get.put<AdService>(ads, permanent: true);
  if (await consent.canRequestAds()) {
    await ads.enableAds();
  }

  runApp(const MyQrGetxApp());
}

class MyQrGetxApp extends StatelessWidget {
  const MyQrGetxApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'AttoQR',
      theme: AppTheme.light(),
      initialBinding: BindingsBuilder(InitialBinding().dependencies),
      initialRoute: AppPages.initial,
      getPages: AppPages.routes,
    );
  }
}
