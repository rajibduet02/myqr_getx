import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:myqr_getx/features/qr_image/controller/qr_image_controller.dart';

void main() {
  test('shared QR pngs are stored under the temp folder and deleted', () async {
    final root = await Directory.systemTemp.createTemp('attoqr_share');
    addTearDown(() async {
      if (await root.exists()) {
        await root.delete(recursive: true);
      }
    });

    final folder = qrShareCacheDirectory(root);
    expect(folder.path.startsWith(root.path), isTrue);
    expect(folder.path.endsWith('${Platform.pathSeparator}qr_share'), isTrue);

    await folder.create();
    final file = File('${folder.path}${Platform.pathSeparator}code.png');
    await file.writeAsBytes(const [1, 2, 3, 4]);
    expect(await file.exists(), isTrue);

    await deleteQrShareFile(file.path);
    expect(await file.exists(), isFalse);
    await deleteQrShareFile(null);
  });
}
