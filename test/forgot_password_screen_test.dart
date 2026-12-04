import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:spendly/controllers/forgot_password_controller.dart';
import 'package:spendly/core/network/api_client.dart';
import 'package:spendly/core/storage/secure_storage_service.dart';
import 'package:spendly/res/components/custom_button.dart';
import 'package:spendly/screens/auth/forgot_password_screen.dart';
import 'package:spendly/utils/app_translations.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.testMode = true;
    Get.reset();
    Get.put<ApiClient>(
      ApiClient(
        baseUrl: 'https://example.com',
        secureStorage: SecureStorageService(),
      ),
    );
  });

  tearDown(() {
    Get.reset();
  });

  testWidgets(
      'ForgotPasswordScreen renders Step 1, Step 2 transition, and password toggle',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        home: const ForgotPasswordScreen(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Step 1 of 2'), findsOneWidget);
    expect(find.text('reset_password'.tr), findsOneWidget);
    expect(find.text('send_reset_link'.tr), findsOneWidget);
    expect(find.byType(CustomButton), findsOneWidget);
    expect(find.text('Verification OTP'), findsNothing);

    // Transition to Step 2 (OTP + New Password)
    final controller = Get.find<ForgotPasswordController>();
    controller.showOtpField.value = true;
    await tester.pumpAndSettle();

    expect(find.text('Step 2 of 2'), findsOneWidget);
    expect(find.text('Verification OTP'), findsOneWidget);
    expect(find.text('New Password'), findsOneWidget);
    expect(find.text('Reset Password'), findsOneWidget);
    expect(find.text('Resend OTP'), findsOneWidget);

    // Toggle password visibility icon
    expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);
    await tester.tap(find.byIcon(Icons.visibility_off_outlined));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);
  });
}
