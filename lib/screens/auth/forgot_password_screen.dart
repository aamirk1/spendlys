import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spendly/controllers/forgot_password_controller.dart';
import 'package:spendly/res/components/custom_button.dart';
import 'package:spendly/screens/auth/components/my_text_field.dart';
import 'package:spendly/utils/colors.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen>
    with SingleTickerProviderStateMixin {
  final ForgotPasswordController controller =
      Get.put(ForgotPasswordController());

  late final AnimationController _animCtrl;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;
  bool _obscurePassword = true;

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _fadeAnim = CurvedAnimation(parent: _animCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
    _animCtrl.forward();
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryText = isDark ? Colors.white : AppColors.textPrimary;
    final secondaryText = isDark ? Colors.white60 : AppColors.textSecondary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      resizeToAvoidBottomInset: true,
      body: Stack(
        children: [
          Positioned(
            top: -60,
            right: -90,
            child: Container(
              width: size.width * 0.72,
              height: size.width * 0.72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.primary.withValues(alpha: isDark ? 0.16 : 0.09),
                    AppColors.primary.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 20,
            left: -90,
            child: Container(
              width: size.width * 0.7,
              height: size.width * 0.7,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.secondary.withValues(alpha: isDark ? 0.12 : 0.07),
                    AppColors.secondary.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Top Back Bar & Step Pill
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 20, 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Material(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.white,
                        shape: const CircleBorder(),
                        elevation: isDark ? 0 : 1,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => Get.back(),
                          child: Container(
                            width: 42,
                            height: 42,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withValues(alpha: 0.1)
                                    : Colors.black.withValues(alpha: 0.06),
                              ),
                            ),
                            child: Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 18,
                              color: primaryText,
                            ),
                          ),
                        ),
                      ),
                      Obx(() {
                        final isStepTwo = controller.showOtpField.value;
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: AppColors.primary
                                .withValues(alpha: isDark ? 0.18 : 0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.22),
                            ),
                          ),
                          child: Text(
                            isStepTwo ? 'Step 2 of 2' : 'Step 1 of 2',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        );
                      }),
                    ],
                  ),
                ),

                // Scrollable Body
                Expanded(
                  child: FadeTransition(
                    opacity: _fadeAnim,
                    child: SlideTransition(
                      position: _slideAnim,
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                        child: Form(
                          key: controller.formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Icon Badge + Title
                              Center(
                                child: Obx(() {
                                  final isStepTwo =
                                      controller.showOtpField.value;
                                  return Container(
                                    width: 78,
                                    height: 78,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: const LinearGradient(
                                        colors: [
                                          AppColors.primary,
                                          AppColors.secondary,
                                        ],
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: AppColors.primary
                                              .withValues(alpha: 0.28),
                                          blurRadius: 22,
                                          offset: const Offset(0, 8),
                                        ),
                                      ],
                                    ),
                                    child: AnimatedSwitcher(
                                      duration:
                                          const Duration(milliseconds: 250),
                                      child: Icon(
                                        isStepTwo
                                            ? Icons.verified_user_rounded
                                            : Icons.lock_reset_rounded,
                                        key: ValueKey(isStepTwo),
                                        color: Colors.white,
                                        size: 36,
                                      ),
                                    ),
                                  );
                                }),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                'reset_password'.tr,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 27,
                                  fontWeight: FontWeight.w800,
                                  color: primaryText,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Obx(() => Text(
                                    controller.showOtpField.value
                                        ? 'Enter the 6-digit OTP sent to your phone and choose a new password.'
                                        : 'forgot_password_subtitle'.tr,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontSize: 14,
                                      height: 1.45,
                                      color: secondaryText,
                                    ),
                                  )),
                              const SizedBox(height: 20),

                              // 2-Step Progress Bar
                              Obx(() {
                                final isStepTwo = controller.showOtpField.value;
                                return Row(
                                  children: [
                                    Expanded(
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 250),
                                        height: 4,
                                        decoration: BoxDecoration(
                                          color: AppColors.primary,
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: AnimatedContainer(
                                        duration:
                                            const Duration(milliseconds: 250),
                                        height: 4,
                                        decoration: BoxDecoration(
                                          color: isStepTwo
                                              ? AppColors.primary
                                              : (isDark
                                                  ? Colors.white
                                                      .withValues(alpha: 0.12)
                                                  : Colors.grey.shade300),
                                          borderRadius:
                                              BorderRadius.circular(4),
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              }),
                              const SizedBox(height: 24),

                              // Form Card
                              Container(
                                padding: const EdgeInsets.all(22),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(24),
                                  color: isDark
                                      ? Colors.white.withValues(alpha: 0.04)
                                      : Colors.white,
                                  border: Border.all(
                                    color: isDark
                                        ? Colors.white.withValues(alpha: 0.08)
                                        : Colors.black.withValues(alpha: 0.05),
                                    width: 1.2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                          alpha: isDark ? 0.22 : 0.05),
                                      blurRadius: 28,
                                      offset: const Offset(0, 10),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    _fieldLabel('Phone Number', secondaryText),
                                    const SizedBox(height: 8),
                                    MyTextField(
                                      controller: controller.phoneController,
                                      hintText: 'Enter your phone number',
                                      obscureText: false,
                                      keyboardType: TextInputType.phone,
                                      prefixIcon: const Icon(
                                        Icons.phone_outlined,
                                        color: AppColors.primary,
                                      ),
                                      validator: (val) {
                                        if (val == null || val.trim().isEmpty) {
                                          return 'Please enter your phone number';
                                        }
                                        if (val.trim().length < 10) {
                                          return 'Please enter a valid phone number';
                                        }
                                        return null;
                                      },
                                    ),
                                    Obx(() {
                                      final showOtp =
                                          controller.showOtpField.value;
                                      return AnimatedSize(
                                        duration:
                                            const Duration(milliseconds: 280),
                                        curve: Curves.easeOutCubic,
                                        child: showOtp
                                            ? Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: [
                                                  const SizedBox(height: 18),
                                                  Row(
                                                    mainAxisAlignment:
                                                        MainAxisAlignment
                                                            .spaceBetween,
                                                    children: [
                                                      Expanded(
                                                        child: _fieldLabel(
                                                            'Verification OTP',
                                                            secondaryText),
                                                      ),
                                                      const SizedBox(width: 8),
                                                      GestureDetector(
                                                        onTap: controller
                                                                .isSending.value
                                                            ? null
                                                            : () async =>
                                                                await controller
                                                                    .requestPasswordReset(),
                                                        child: Text(
                                                          controller.isSending
                                                                  .value
                                                              ? 'Sending...'
                                                              : 'Resend OTP',
                                                          style:
                                                              const TextStyle(
                                                            fontSize: 12,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: AppColors
                                                                .primary,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 8),
                                                  MyTextField(
                                                    controller: controller
                                                        .otpController,
                                                    hintText:
                                                        'Enter 6-digit OTP',
                                                    obscureText: false,
                                                    keyboardType:
                                                        TextInputType.number,
                                                    prefixIcon: const Icon(
                                                      Icons.pin_outlined,
                                                      color: AppColors.primary,
                                                    ),
                                                    validator: (val) {
                                                      if (!controller
                                                          .showOtpField.value) {
                                                        return null;
                                                      }
                                                      if (val == null ||
                                                          val.trim().length !=
                                                              6) {
                                                        return 'Please enter the 6-digit OTP';
                                                      }
                                                      return null;
                                                    },
                                                  ),
                                                  const SizedBox(height: 18),
                                                  _fieldLabel('New Password',
                                                      secondaryText),
                                                  const SizedBox(height: 8),
                                                  MyTextField(
                                                    controller: controller
                                                        .newPasswordController,
                                                    hintText:
                                                        'Minimum 6 characters',
                                                    obscureText:
                                                        _obscurePassword,
                                                    keyboardType: TextInputType
                                                        .visiblePassword,
                                                    prefixIcon: const Icon(
                                                      Icons
                                                          .lock_outline_rounded,
                                                      color: AppColors.primary,
                                                    ),
                                                    suffixIcon: IconButton(
                                                      icon: Icon(
                                                        _obscurePassword
                                                            ? Icons
                                                                .visibility_off_outlined
                                                            : Icons
                                                                .visibility_outlined,
                                                        size: 20,
                                                        color: secondaryText,
                                                      ),
                                                      onPressed: () {
                                                        setState(() {
                                                          _obscurePassword =
                                                              !_obscurePassword;
                                                        });
                                                      },
                                                    ),
                                                    validator: (val) {
                                                      if (!controller
                                                          .showOtpField.value) {
                                                        return null;
                                                      }
                                                      if (val == null ||
                                                          val.length < 6) {
                                                        return 'Password must be at least 6 characters';
                                                      }
                                                      return null;
                                                    },
                                                  ),
                                                ],
                                              )
                                            : const SizedBox.shrink(),
                                      );
                                    }),
                                    const SizedBox(height: 24),
                                    Obx(() {
                                      final isStepTwo =
                                          controller.showOtpField.value;
                                      return CustomButton(
                                        text: isStepTwo
                                            ? 'Reset Password'
                                            : 'send_reset_link'.tr,
                                        isLoading: isStepTwo
                                            ? controller.isResetting.value
                                            : controller.isSending.value,
                                        gradient: const LinearGradient(
                                          colors: [
                                            AppColors.primary,
                                            AppColors.secondary,
                                          ],
                                          begin: Alignment.centerLeft,
                                          end: Alignment.centerRight,
                                        ),
                                        borderRadius: 16,
                                        height: 54,
                                        onPressed: () async {
                                          if (!controller
                                              .formKey.currentState!
                                              .validate()) {
                                            return;
                                          }
                                          if (isStepTwo) {
                                            await controller.resetPassword();
                                          } else {
                                            await controller
                                                .requestPasswordReset();
                                          }
                                        },
                                      );
                                    }),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),

                              // Back to Sign In
                              Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                children: [
                                  Text(
                                    'Remember your password? ',
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      color: secondaryText,
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: () => Get.back(),
                                    child: const Text(
                                      'Sign In',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(String label, Color color) {
    return Text(
      label,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: color,
        letterSpacing: 0.2,
      ),
    );
  }
}
