import 'dart:io';

import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:get/get.dart';
import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/services/ad_service.dart';
import '../../../core/theme/app_colors.dart';

/// Cache folder for a QR PNG that exists only while the share sheet is open.
Directory qrShareCacheDirectory(Directory temporaryRoot) {
  return Directory(
    '${temporaryRoot.path}${Platform.pathSeparator}qr_share',
  );
}

Future<void> deleteQrShareFile(String? path) async {
  if (path == null || path.isEmpty) {
    return;
  }
  final file = File(path);
  if (await file.exists()) {
    await file.delete();
  }
}

class QrImageController extends GetxController {
  final AdService adService = Get.find<AdService>();
  final screenshotController = ScreenshotController();

  late final String qrString;

  @override
  void onInit() {
    super.onInit();
    qrString = Get.arguments as String? ?? '';
  }

  Future<void> shareScreenshot() async {
    String? savedPath;
    try {
      final root = await getTemporaryDirectory();
      final folder = qrShareCacheDirectory(root);
      if (await folder.exists()) {
        await for (final entity in folder.list()) {
          if (entity is File) {
            try {
              await entity.delete();
            } catch (_) {}
          }
        }
      }
      savedPath = await screenshotController.captureAndSave(
        folder.path,
        delay: const Duration(milliseconds: 200),
        pixelRatio: 2,
      );
      if (savedPath == null) {
        _showShareError();
        return;
      }

      await Share.shareXFiles([XFile(savedPath)]);
    } catch (_) {
      _showShareError();
    } finally {
      await deleteQrShareFile(savedPath);
    }
  }

  void _showShareError() {
    Fluttertoast.showToast(
      msg: 'Unable to share QR image. Please try again.',
      toastLength: Toast.LENGTH_SHORT,
      gravity: ToastGravity.CENTER,
      backgroundColor: AppColors.primary,
      textColor: Colors.white,
    );
  }
}
