import 'package:get/get.dart';
import 'package:spendly/controllers/sign_in_controller.dart';
import 'package:spendly/controllers/auth_controller.dart';
import 'package:spendly/services/auth_service.dart';

class AuthBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<AuthService>()) {
      Get.lazyPut(() => AuthService(), fenix: true);
    }
    if (!Get.isRegistered<SignInController>()) {
      Get.lazyPut(() => SignInController(), fenix: true);
    }
    if (!Get.isRegistered<AuthController>()) {
      Get.lazyPut(() => AuthController(), fenix: true);
    }
  }
}
