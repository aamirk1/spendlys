import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spendly/core/bindings/initial_binding.dart';
import 'package:spendly/res/routes/routes.dart';
import 'package:spendly/res/routes/smooth_transition.dart';

import 'package:spendly/controllers/localization_controller.dart';
import 'package:spendly/controllers/theme_controller.dart';
import 'package:spendly/utils/app_translations.dart';
import 'package:spendly/utils/app_themes.dart';

import 'package:spendly/res/routes/routes_name.dart';
import 'package:firebase_analytics/firebase_analytics.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final LocalizationController localizationController =
        Get.put(LocalizationController());
    final ThemeController themeController = Get.put(ThemeController());

    return GetMaterialApp(
      initialBinding: InitialBinding(),
      debugShowCheckedModeBanner: false,
      title: "DailyBachat",
      theme: AppThemes.lightTheme,
      darkTheme: AppThemes.darkTheme,
      themeMode: themeController.theme,
      translations: AppTranslations(),
      locale: localizationController.getLocale,
      fallbackLocale: const Locale('en', 'US'),
      getPages: AppRoutes.appRoutes(),
      initialRoute: RoutesName.splashScreen,
      navigatorObservers: [
        FirebaseAnalyticsObserver(analytics: FirebaseAnalytics.instance),
      ],
      // Global: silky-smooth slide + fade transition across all routes
      customTransition: SmoothPageTransition(),
      transitionDuration: const Duration(milliseconds: 300),
      // Remove overscroll glow for a smoother feel
      scrollBehavior: const _NoGlowScrollBehavior(),
      builder: (context, child) {
        return GestureDetector(
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: child!,
        );
      },
    );
  }
}

/// Removes the Android overscroll glow indicator and enables smooth bouncing physics app-wide.
class _NoGlowScrollBehavior extends ScrollBehavior {
  const _NoGlowScrollBehavior();

  @override
  ScrollPhysics getScrollPhysics(BuildContext context) {
    return const BouncingScrollPhysics();
  }

  @override
  Widget buildOverscrollIndicator(
      BuildContext context, Widget child, ScrollableDetails details) {
    return child; // No glow
  }
}
