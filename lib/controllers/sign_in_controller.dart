import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:spendly/controllers/localization_controller.dart';
import 'package:spendly/core/error/app_error_handler.dart';
import 'package:spendly/models/myuser.dart';
import 'package:spendly/res/routes/routes_name.dart';
import 'package:spendly/utils/utils.dart';
import 'package:spendly/core/network/api_client.dart';
import 'package:spendly/core/network/api_constants.dart';
import 'package:spendly/services/auth_service.dart';
import 'package:spendly/core/storage/secure_storage_service.dart';

enum AuthMode { login, signup }

class SignInController extends GetxController {
  final ApiClient _apiClient = Get.find<ApiClient>();
  final SecureStorageService _secureStorage = Get.find<SecureStorageService>();
  final AuthService _authService = Get.find<AuthService>();

  final FirebaseAuth auth = FirebaseAuth.instance;
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final DeviceInfoPlugin _deviceInfoPlugin = DeviceInfoPlugin();

  final GetStorage box = GetStorage();

  // Controllers
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final phoneController = TextEditingController();
  final nameController = TextEditingController(); // Added for Signup

  final formKey = GlobalKey<FormState>();

  // State
  var authMode = AuthMode.login.obs;
  var isLoading = false.obs;
  var isEmailLogin = true.obs;
  var signInRequired = false.obs; // Keeping as alias for now if used elsewhere
  var obscurePassword = true.obs;
  var errorMsg = Rx<String?>(null);

  // Phone Auth Variables
  var verificationId = "".obs;
  var forceResendingToken = Rx<int?>(null);
  var phoneNumber = "".obs;

  // Password Strength (from SignUpController)
  var containsUpperCase = false.obs;
  var containsLowerCase = false.obs;
  var containsNumber = false.obs;
  var containsSpecialChar = false.obs;
  var contains8Length = false.obs;

  // Timer Variables
  var resendAfter = 60.obs;
  var canResend = false.obs;
  Timer? _timer;

  void startResendTimer() {
    canResend.value = false;
    resendAfter.value = 60;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (resendAfter.value > 0) {
        resendAfter.value--;
      } else {
        canResend.value = true;
        _timer?.cancel();
      }
    });
  }

  void toggleAuthMode() {
    authMode.value =
        authMode.value == AuthMode.login ? AuthMode.signup : AuthMode.login;
    clearFields();
  }

  void toggleLoginMethod() {
    isEmailLogin.value = !isEmailLogin.value;
    clearFields();
  }

  void clearFields() {
    emailController.clear();
    passwordController.clear();
    phoneController.clear();
    nameController.clear();
    isLoading.value = false;
    signInRequired.value = false;
    errorMsg.value = null;
    // Reset password strength badges
    containsUpperCase.value = false;
    containsLowerCase.value = false;
    containsNumber.value = false;
    containsSpecialChar.value = false;
    contains8Length.value = false;
  }

  void togglePasswordVisibility() {
    obscurePassword.value = !obscurePassword.value;
  }

  void checkPasswordStrength(String val) {
    containsUpperCase.value = val.contains(RegExp(r'[A-Z]'));
    containsLowerCase.value = val.contains(RegExp(r'[a-z]'));
    containsNumber.value = val.contains(RegExp(r'[0-9]'));
    containsSpecialChar.value =
        val.contains(RegExp(r'[!@#₹&*~`()%\-_+=;:,.<>?/"\[\]{}|^]'));
    contains8Length.value = val.length >= 8;
  }

  Future<void> requestAccountDeletion(String reason) async {
    if (reason.isEmpty) {
      Utils.showSnackbar("Error", "Please provide a reason for deletion");
      return;
    }

    try {
      Utils.showLoadingDialog();
      final user = auth.currentUser;
      if (user == null) throw Exception("User not logged in");

      await _apiClient.post(ApiConstants.deleteRequest, data: {
        'user_id': user.uid,
        'reason': reason,
      }).timeout(const Duration(seconds: 20));

      Get.back(); // Close loading dialog
      Utils.showSnackbar(
          "Success", "Deletion request submitted. Admin will review it.",
          isError: false);
    } catch (e) {
      Get.back(); // Close loading dialog
      AppErrorHandler.handleError(e, customTitle: "Request Failed");
    }
  }

  Future<void> deleteAccountPermanently() async {
    try {
      Utils.showLoadingDialog();

      // 1. Call the backend to delete data
      await _apiClient
          .delete(ApiConstants.deleteAccount)
          .timeout(const Duration(seconds: 20));

      // 2. Sign out from Firebase
      await auth.signOut().timeout(const Duration(seconds: 10));

      // 3. Clear local storage
      await _secureStorage.clearAll();
      box.erase();

      Get.back(); // Close loading dialog

      Utils.showSnackbar(
          "Success", "Your account and data have been permanently deleted.",
          isError: false);

      // 4. Navigate to login
      Get.offAllNamed(RoutesName.loginView);
    } catch (e) {
      Get.back(); // Close loading dialog
      AppErrorHandler.handleError(e, customTitle: "Delete Failed");
    }
  }

  var isSigningUpFlow =
      false.obs; // To track if we are in signup or login flow for OTP

  Future<void> signIn() async {
    if (emailController.text.isEmpty || passwordController.text.isEmpty) {
      Utils.showSnackbar("Error", "Please fill in all fields");
      return;
    }

    signInRequired.value = true;
    errorMsg.value = null;

    try {
      // Fetch Device Info & FCM Token
      String deviceInfo = await _getDeviceDetails();
      String? fcmToken = await _firebaseMessaging.getToken().timeout(
            const Duration(seconds: 15),
            onTimeout: () => null, // Proceed without FCM token if it times out
          );

      final response = await _apiClient.post(ApiConstants.login, data: {
        'email': emailController.text.trim(),
        'password': passwordController.text.trim(),
        'device_info': deviceInfo,
        'fcm_token': fcmToken,
      }).timeout(const Duration(seconds: 20));

      final data = response.data;
      final accessToken = data['access_token'];
      final customToken = data['firebase_custom_token'];
      final userData = data['user'];

      // Sign in to Firebase using Custom Token
      if (customToken != null) {
        await auth
            .signInWithCustomToken(customToken)
            .timeout(const Duration(seconds: 20));
      }

      await _finalizeLogin(userData, accessToken, deviceInfo, fcmToken)
          .timeout(const Duration(seconds: 20));

      // Save credentials for auto-login
      await _secureStorage.saveCredentials(
          emailController.text.trim(), passwordController.text.trim());
    } catch (e) {
      AppErrorHandler.handleError(e);
    } finally {
      signInRequired.value = false;
    }
  }

  Future<void> handleSignUp() async {
    if (nameController.text.isEmpty ||
        emailController.text.isEmpty ||
        phoneController.text.isEmpty ||
        passwordController.text.isEmpty) {
      Utils.showSnackbar("Error", "Please fill in all fields");
      return;
    }

    if (phoneController.text.trim().length != 10) {
      Utils.showSnackbar("Error", "Please enter a valid 10-digit phone number");
      return;
    }

    isSigningUpFlow.value = true;
    await sendOTP();
  }

  Future<void> sendOTP([String? phone]) async {
    if (phone != null) {
      phoneController.text = phone.replaceAll("+91", "");
    }

    if (phoneController.text.isEmpty) {
      Utils.showSnackbar("Error", "Please enter your phone number");
      return;
    }

    isLoading.value = true;
    signInRequired.value = true;
    String phoneNumberStr = phoneController.text.trim();

    // Format phone number to E.164
    String formattedPhone = phoneNumberStr.replaceAll(RegExp(r'[^0-9+]'), "");
    if (!formattedPhone.startsWith("+")) {
      formattedPhone = "+91$formattedPhone"; // Defaulting to +91 for India
    }
    phoneNumber.value = formattedPhone;

    final completer = Completer<void>();
    Timer? timeoutTimer;

    // Timeout of 25 seconds for OTP sending
    timeoutTimer = Timer(const Duration(seconds: 25), () {
      if (!completer.isCompleted) {
        isLoading.value = false;
        signInRequired.value = false;
        final error = TimeoutException(
            "OTP request timed out. Please check your internet connection and try again.");
        AppErrorHandler.handleError(error);
        completer.completeError(error);
      }
    });

    try {
      await _authService.sendOTP(
        phoneNumber: formattedPhone,
        forceResendingToken: forceResendingToken.value,
        codeSent: (id, resendToken) {
          timeoutTimer?.cancel();
          verificationId.value = id;
          box.write('verificationId', id); // Persist ID
          forceResendingToken.value = resendToken;
          isLoading.value = false;
          signInRequired.value = false;

          // Only navigate if we are NOT already on the OTP screen
          if (Get.currentRoute != RoutesName.otpVerifyView) {
            startResendTimer();
            Get.toNamed(RoutesName.otpVerifyView,
                arguments: {'fromSignIn': true});
          } else {
            startResendTimer();
            Utils.showSnackbar('Success', 'OTP resent successfully',
                isError: false);
          }
          if (!completer.isCompleted) completer.complete();
        },
        verificationFailed: (e) {
          timeoutTimer?.cancel();
          isLoading.value = false;
          signInRequired.value = false;
          AppErrorHandler.handleError(e);
          if (!completer.isCompleted) completer.completeError(e);
        },
        verificationCompleted: (PhoneAuthCredential credential) async {
          // Auto-verification on Android
          try {
            UserCredential userCredential = await auth
                .signInWithCredential(credential)
                .timeout(const Duration(seconds: 20));
            User? user = userCredential.user;
            if (user != null) {
              // Ensure we are not already processing another sync
              if (isLoading.value) return;
              isLoading.value = true;

              if (isSigningUpFlow.value) {
                await syncSignUpWithBackend(user)
                    .timeout(const Duration(seconds: 20));
              } else {
                await syncUserByFirebaseToken(user)
                    .timeout(const Duration(seconds: 20));
              }
            }
          } catch (e) {
            AppErrorHandler.handleError(e);
          } finally {
            isLoading.value = false;
          }
        },
      );
    } catch (e) {
      timeoutTimer?.cancel();
      isLoading.value = false;
      signInRequired.value = false;
      AppErrorHandler.handleError(e);
      if (!completer.isCompleted) completer.completeError(e);
    }

    return completer.future;
  }

  Future<void> verifyOTP(String smsCode) async {
    isLoading.value = true;
    try {
      // Try to get verificationId from storage if it's empty in memory
      if (verificationId.value.isEmpty) {
        verificationId.value = box.read('verificationId') ?? "";
      }

      UserCredential userCredential = await _authService
          .verifyOTP(
            verificationId: verificationId.value,
            smsCode: smsCode,
          )
          .timeout(const Duration(seconds: 20));

      User? user = userCredential.user;
      if (user != null) {
        box.remove('verificationId'); // Clear storage on success
        if (isSigningUpFlow.value) {
          await syncSignUpWithBackend(user)
              .timeout(const Duration(seconds: 20));
        } else {
          await syncUserByFirebaseToken(user)
              .timeout(const Duration(seconds: 20));
        }
      }
    } catch (e) {
      AppErrorHandler.handleError(e);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> syncSignUpWithBackend(User firebaseUser) async {
    try {
      String deviceInfo = await _getDeviceDetails();
      String? fcmToken = await _firebaseMessaging.getToken().timeout(
            const Duration(seconds: 10),
            onTimeout: () => null,
          );

      final response = await _apiClient.post(ApiConstants.syncUser, data: {
        'id': firebaseUser.uid,
        'email': emailController.text.trim(),
        'name': nameController.text.trim(),
        'phone_number': firebaseUser.phoneNumber,
        'password': passwordController.text.trim(),
        'device_info': deviceInfo,
        'fcm_token': fcmToken,
      }).timeout(const Duration(seconds: 20));

      await _finalizeLogin(response.data['user'], response.data['access_token'],
              deviceInfo, fcmToken)
          .timeout(const Duration(seconds: 20));

      await _secureStorage.saveCredentials(
          emailController.text.trim(), passwordController.text.trim());
    } catch (e) {
      AppErrorHandler.handleError(e);
      rethrow;
    }
  }

  Future<void> syncUserByFirebaseToken(User firebaseUser) async {
    try {
      String deviceInfo = await _getDeviceDetails();
      String? fcmToken = await _firebaseMessaging.getToken().timeout(
            const Duration(seconds: 10),
            onTimeout: () => null,
          );

      // Sanitize phone number for email fallback (remove +)
      String safePhone = (firebaseUser.phoneNumber ?? "").replaceAll("+", "");
      if (safePhone.isEmpty) safePhone = firebaseUser.uid.substring(0, 10);

      // Backend requires email and password in UserCreate schema used by /sync
      final response = await _apiClient.post(ApiConstants.syncUser, data: {
        'id': firebaseUser.uid,
        'email': firebaseUser.email ??
            (emailController.text.isNotEmpty
                ? emailController.text.trim()
                : "$safePhone@dailybachat.com"),
        'password': passwordController.text.isNotEmpty
            ? passwordController.text.trim()
            : "firebase_sync_placeholder", // Don't send empty string to backend
        'phone_number': firebaseUser.phoneNumber,
        'name': firebaseUser.displayName ??
            (nameController.text.isNotEmpty
                ? nameController.text.trim()
                : "User"),
        'device_info': deviceInfo,
        'fcm_token': fcmToken,
      }).timeout(const Duration(seconds: 20));

      if (response.data != null && response.data['user'] != null) {
        await _finalizeLogin(response.data['user'],
                response.data['access_token'], deviceInfo, fcmToken)
            .timeout(const Duration(seconds: 20));
      } else {
        throw Exception("Invalid response from server during sync");
      }
    } catch (e) {
      AppErrorHandler.handleError(e);
      rethrow;
    }
  }

  Future<void> _finalizeLogin(dynamic userData, String? accessToken,
      String deviceInfo, String? fcmToken) async {
    if (userData == null) {
      Utils.showSnackbar("Error", "User data not found. Please try again.");
      return;
    }

    if (accessToken != null) {
      await _secureStorage.saveToken(accessToken);
    }

    MyUser myUser = MyUser(
      userId: userData['id'] ?? '',
      name: userData['name'] ?? '',
      email: userData['email'] ?? '',
      phoneNumber: userData['phone_number'] ?? '',
      lastLogin: Timestamp.now(),
      isPremium: userData['is_premium'] ?? false,
      referralCode: userData['referral_code'],
      referredById: userData['referred_by_id'],
      referralCount: userData['referral_count'] ?? 0,
    );

    // Sync to Firestore using WriteBatch
    try {
      final batch = FirebaseFirestore.instance.batch();
      final userDocRef =
          FirebaseFirestore.instance.collection('users').doc(myUser.userId);
      batch.set(userDocRef, myUser.toMap(), SetOptions(merge: true));
      await batch.commit().timeout(const Duration(seconds: 10));
    } catch (fe) {
      debugPrint("Firestore sync failed: $fe");
    }

    box.write("isLoggedIn", true);
    box.write("userId", myUser.userId);
    box.write("name", myUser.name);
    box.write("email", myUser.email);
    box.write("phoneNumber", myUser.phoneNumber);
    box.write("isPremium", myUser.isPremium);
    box.write("deviceInfo", deviceInfo);
    box.write("fcmToken", fcmToken);
    box.write("referralCode", myUser.referralCode);
    box.write("referredById", myUser.referredById);
    box.write("referralCount", myUser.referralCount);

    signInRequired.value = false;

    Get.offAllNamed(RoutesName.languageSelection, arguments: myUser);
  }

  Future<String> _getDeviceDetails() async {
    if (Platform.isAndroid) {
      AndroidDeviceInfo androidInfo = await _deviceInfoPlugin.androidInfo;
      return 'Android ${androidInfo.version.release}, ${androidInfo.model}';
    } else if (Platform.isIOS) {
      IosDeviceInfo iosInfo = await _deviceInfoPlugin.iosInfo;
      return 'iOS ${iosInfo.systemVersion}, ${iosInfo.name}';
    } else {
      return 'Unknown Device';
    }
  }

  Future<void> syncUserWithBackend(
      MyUser user, String deviceInfo, String? fcmToken) async {
    try {
      await _apiClient.post(ApiConstants.syncUser, data: {
        'id': user.userId,
        'email': user.email,
        'name': user.name,
        'phone_number': user.phoneNumber,
        'device_info': deviceInfo,
        'fcm_token': fcmToken,
      }).timeout(const Duration(seconds: 20));
      print("User synced with backend successfully.");
    } catch (e) {
      print("Warning: Failed to sync user with backend: $e");
    }
  }

  Future<void> performBackgroundSilentLogin() async {
    try {
      final credentials = await _secureStorage.getCredentials();
      final email = credentials['email'];
      final password = credentials['password'];

      String deviceInfo = await _getDeviceDetails();
      String? fcmToken = await _firebaseMessaging.getToken().timeout(
            const Duration(seconds: 10),
            onTimeout: () => null,
          );
      dynamic userData;
      String? accessToken;

      if (email != null &&
          password != null &&
          email.isNotEmpty &&
          password.isNotEmpty) {
        final response = await _apiClient.post(ApiConstants.login, data: {
          'email': email.trim(),
          'password': password.trim(),
          'device_info': deviceInfo,
          'fcm_token': fcmToken,
        }).timeout(const Duration(seconds: 20));

        final data = response.data;
        accessToken = data['access_token'];
        final customToken = data['firebase_custom_token'];
        userData = data['user'];

        if (customToken != null) {
          await auth
              .signInWithCustomToken(customToken)
              .timeout(const Duration(seconds: 20));
        }
      } else {
        final firebaseUser = auth.currentUser;
        if (firebaseUser != null) {
          String safePhone =
              (firebaseUser.phoneNumber ?? "").replaceAll("+", "");
          if (safePhone.isEmpty) safePhone = firebaseUser.uid.substring(0, 10);

          final response = await _apiClient.post(ApiConstants.syncUser, data: {
            'id': firebaseUser.uid,
            'email': firebaseUser.email ?? "$safePhone@dailybachat.com",
            'password': "firebase_sync_placeholder",
            'phone_number': firebaseUser.phoneNumber,
            'name': firebaseUser.displayName ?? "User",
            'device_info': deviceInfo,
            'fcm_token': fcmToken,
          }).timeout(const Duration(seconds: 20));

          if (response.data != null && response.data['user'] != null) {
            userData = response.data['user'];
            accessToken = response.data['access_token'];
          }
        }
      }

      if (userData != null) {
        if (accessToken != null) {
          await _secureStorage.saveToken(accessToken);
        }

        MyUser myUser = MyUser(
          userId: userData['id'] ?? '',
          name: userData['name'] ?? '',
          email: userData['email'] ?? '',
          phoneNumber: userData['phone_number'] ?? '',
          lastLogin: Timestamp.now(),
          isPremium: userData['is_premium'] ?? false,
        );

        box.write("isLoggedIn", true);
        box.write("userId", myUser.userId);
        box.write("name", myUser.name);
        box.write("email", myUser.email);
        box.write("phoneNumber", myUser.phoneNumber);
        box.write("isPremium", myUser.isPremium);
        box.write("deviceInfo", deviceInfo);
        box.write("fcmToken", fcmToken);

        print("Background silent login successful: ${myUser.userId}");
      } else {
        print("Background silent login failed: No credentials or user found.");
      }
    } catch (e) {
      print("Warning: Background silent login failed: $e");
    }
  }

  Future<void> logout() async {
    _timer?.cancel();
    try {
      await auth.signOut().timeout(const Duration(seconds: 10));
    } catch (e) {
      debugPrint("Auth sign out error: $e");
    }
    final savedLocale =
        box.read<String>(LocalizationController.languageStorageKey);
    await _secureStorage.clearAll();
    box.erase();
    if (savedLocale != null) {
      box.write(LocalizationController.languageStorageKey, savedLocale);
    }
    Get.deleteAll(); // Dispose non-permanent controllers
    Get.offAllNamed(RoutesName.loginView);
  }

  @override
  void onClose() {
    _timer?.cancel();
    super.onClose();
  }
}
