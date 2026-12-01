import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

class AppLanguageOption {
  final String languageCode;
  final String countryCode;
  final String nativeName;
  final String englishName;
  final String badge;
  final String tagline;

  const AppLanguageOption({
    required this.languageCode,
    required this.countryCode,
    required this.nativeName,
    required this.englishName,
    required this.badge,
    required this.tagline,
  });

  String get localeKey => '${languageCode}_$countryCode';
  Locale get locale => Locale(languageCode, countryCode);
}

class LocalizationController extends GetxController {
  static const String defaultLocaleCode = 'en_US';
  static const String languageStorageKey = 'languageCode';
  static const String languageSelectedKey = 'hasSelectedLanguage';

  static const List<AppLanguageOption> supportedLanguages = [
    AppLanguageOption(
      languageCode: 'en',
      countryCode: 'US',
      nativeName: 'English',
      englishName: 'English',
      badge: 'EN',
      tagline: 'Default language',
    ),
    AppLanguageOption(
      languageCode: 'en',
      countryCode: 'IN',
      nativeName: 'Hinglish',
      englishName: 'Hinglish',
      badge: 'Hg',
      tagline: 'Hindi + English (Roman)',
    ),
    AppLanguageOption(
      languageCode: 'hi',
      countryCode: 'IN',
      nativeName: 'हिन्दी',
      englishName: 'Hindi',
      badge: 'हि',
      tagline: 'हिंदी में जारी रखें',
    ),
    AppLanguageOption(
      languageCode: 'mr',
      countryCode: 'IN',
      nativeName: 'मराठी',
      englishName: 'Marathi',
      badge: 'म',
      tagline: 'मराठीत पुढे जा',
    ),
    AppLanguageOption(
      languageCode: 'gu',
      countryCode: 'IN',
      nativeName: 'ગુજરાતી',
      englishName: 'Gujarati',
      badge: 'गु',
      tagline: 'ગુજરાતીમાં આગળ વધો',
    ),
  ];

  final box = GetStorage();
  final currentLocale = defaultLocaleCode.obs;

  @override
  void onInit() {
    super.onInit();
    final String? storedLocale = box.read<String>(languageStorageKey);
    final isSupported = storedLocale != null &&
        supportedLanguages.any((lang) => lang.localeKey == storedLocale);
    if (isSupported) {
      currentLocale.value = storedLocale;
    } else {
      currentLocale.value = defaultLocaleCode;
      box.write(languageStorageKey, defaultLocaleCode);
    }
  }

  bool get hasSelectedLanguage => box.read(languageSelectedKey) == true;

  void changeLanguage(String languageCode, String countryCode,
      {bool markSelected = true}) {
    final locale = Locale(languageCode, countryCode);
    currentLocale.value = '${languageCode}_$countryCode';
    box.write(languageStorageKey, currentLocale.value);
    if (markSelected) {
      box.write(languageSelectedKey, true);
    }
    Get.updateLocale(locale);
  }

  void confirmLanguageSelection() {
    box.write(languageStorageKey, currentLocale.value);
    box.write(languageSelectedKey, true);
    Get.updateLocale(getLocale);
  }

  void resetLanguageSelectionPrompt() {
    box.remove(languageSelectedKey);
  }

  Locale get getLocale {
    if (currentLocale.value.contains('_')) {
      final parts = currentLocale.value.split('_');
      return Locale(parts[0], parts[1]);
    }
    return const Locale('en', 'US');
  }
}
