import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:myqr_getx/core/services/ad_service.dart';
import 'package:myqr_getx/core/services/firebase_service.dart';
import 'package:myqr_getx/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.testMode = true;
    Get.reset();
    // Register test-safe services before InitialBinding runs.
    Get.put<AdService>(AdService(), permanent: true);
    Get.put<FirebaseService>(FirebaseService(), permanent: true);
  });

  tearDown(Get.reset);

  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MyQrGetxApp());
    await tester.pump();
    expect(find.text('AttoQR'), findsOneWidget);
  });
}
