import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:intl/intl.dart';
import 'package:speech_to_text/speech_recognition_error.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:spendly/controllers/expenseController.dart';
import 'package:spendly/controllers/incomeController.dart';
import 'package:spendly/controllers/loan_controller.dart';
import 'package:spendly/controllers/localization_controller.dart';
import 'package:spendly/core/services/voice_command_parser.dart';
import 'package:spendly/models/loan_modal.dart';
import 'package:spendly/services/auth_service.dart';
import 'package:spendly/utils/utils.dart';

class VoiceLanguageChoice {
  final String localeId;
  final String label;
  final String ttsCode;

  const VoiceLanguageChoice({
    required this.localeId,
    required this.label,
    required this.ttsCode,
  });
}

class VoiceQueryAnswer {
  final String title;
  final String primaryValue;
  final String subtitle;
  final String spokenText;
  final String? searchQuery;
  final String ledgerTabHint; // 'expense', 'loan', 'business'

  const VoiceQueryAnswer({
    required this.title,
    required this.primaryValue,
    required this.subtitle,
    required this.spokenText,
    this.searchQuery,
    this.ledgerTabHint = 'expense',
  });
}

class VoiceAssistantService extends GetxService {
  static const String _voiceLocaleStorageKey = 'voice_locale_id';

  static const List<VoiceLanguageChoice> supportedVoiceLanguages = [
    VoiceLanguageChoice(
      localeId: 'hi_IN',
      label: 'हिन्दी',
      ttsCode: 'hi-IN',
    ),
    VoiceLanguageChoice(
      localeId: 'en_IN',
      label: 'Hinglish',
      ttsCode: 'en-IN',
    ),
    VoiceLanguageChoice(
      localeId: 'mr_IN',
      label: 'मराठी',
      ttsCode: 'mr-IN',
    ),
    VoiceLanguageChoice(
      localeId: 'gu_IN',
      label: 'ગુજરાતી',
      ttsCode: 'gu-IN',
    ),
    VoiceLanguageChoice(
      localeId: 'en_US',
      label: 'English',
      ttsCode: 'en-US',
    ),
  ];

  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final GetStorage _storage = GetStorage();

  final RxBool isListening = false.obs;
  final RxBool isInitialized = false.obs;
  final RxBool isSpeaking = false.obs;
  final RxDouble soundLevel = 0.0.obs;
  final RxString recognizedText = ''.obs;
  final RxString errorMessage = ''.obs;
  final RxString selectedLocaleId = 'hi_IN'.obs;

  List<LocaleName> _deviceLocales = const [];
  bool _ttsInitialized = false;

  @override
  void onInit() {
    super.onInit();
    _loadPreferredVoiceLocale();
  }

  void _loadPreferredVoiceLocale() {
    final saved = _storage.read<String>(_voiceLocaleStorageKey);
    if (saved != null &&
        supportedVoiceLanguages.any((l) => l.localeId == saved)) {
      selectedLocaleId.value = saved;
      return;
    }

    if (Get.isRegistered<LocalizationController>()) {
      final appLocale = Get.find<LocalizationController>().currentLocale.value;
      if (supportedVoiceLanguages.any((l) => l.localeId == appLocale)) {
        selectedLocaleId.value = appLocale;
        return;
      }
    }
    selectedLocaleId.value = 'hi_IN';
  }

  void setVoiceLocale(String localeId) {
    selectedLocaleId.value = localeId;
    _storage.write(_voiceLocaleStorageKey, localeId);
  }

  VoiceLanguageChoice get activeLanguageChoice {
    return supportedVoiceLanguages.firstWhere(
      (l) => l.localeId == selectedLocaleId.value,
      orElse: () => supportedVoiceLanguages.first,
    );
  }

  Future<bool> ensureSpeechReady() async {
    if (isInitialized.value) return true;
    try {
      final ok = await _speech.initialize(
        onStatus: _onSpeechStatus,
        onError: _onSpeechError,
      );
      isInitialized.value = ok;
      if (ok) {
        try {
          _deviceLocales = await _speech.locales();
        } catch (_) {
          _deviceLocales = const [];
        }
      } else {
        errorMessage.value =
            'Microphone or speech recognition is not available on this device.';
      }
      return ok;
    } catch (e) {
      errorMessage.value = 'Unable to start speech recognition: $e';
      isInitialized.value = false;
      return false;
    }
  }

  Future<void> _ensureTtsReady() async {
    if (_ttsInitialized) return;
    try {
      await _tts.setSpeechRate(0.46);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);
      _tts.setStartHandler(() => isSpeaking.value = true);
      _tts.setCompletionHandler(() => isSpeaking.value = false);
      _tts.setCancelHandler(() => isSpeaking.value = false);
      _tts.setErrorHandler((_) => isSpeaking.value = false);
      _ttsInitialized = true;
    } catch (e) {
      debugPrint('TTS init error: $e');
    }
  }

  Future<void> speak(String text) async {
    if (text.trim().isEmpty) return;
    try {
      await _ensureTtsReady();
      await _tts.stop();
      await _tts.setLanguage(activeLanguageChoice.ttsCode);
      isSpeaking.value = true;
      await _tts.speak(text);
    } catch (e) {
      isSpeaking.value = false;
      debugPrint('TTS speak error: $e');
    }
  }

  Future<void> stopSpeaking() async {
    try {
      await _tts.stop();
    } catch (_) {}
    isSpeaking.value = false;
  }

  String _resolveDeviceLocaleId(String preferred) {
    if (_deviceLocales.isEmpty) return preferred;
    final normalizedPref = preferred.replaceAll('-', '_').toLowerCase();
    for (final loc in _deviceLocales) {
      if (loc.localeId.replaceAll('-', '_').toLowerCase() == normalizedPref) {
        return loc.localeId;
      }
    }
    final langPrefix = normalizedPref.split('_').first;
    for (final loc in _deviceLocales) {
      if (loc.localeId.toLowerCase().startsWith(langPrefix)) {
        return loc.localeId;
      }
    }
    return preferred;
  }

  Future<bool> startListening({
    required void Function(String text, bool isFinal) onResult,
    VoidCallback? onDone,
    Duration listenFor = const Duration(seconds: 25),
    Duration pauseFor = const Duration(seconds: 3),
  }) async {
    await stopSpeaking();
    errorMessage.value = '';
    recognizedText.value = '';

    final ready = await ensureSpeechReady();
    if (!ready) return false;

    try {
      final resolvedLocale = _resolveDeviceLocaleId(selectedLocaleId.value);
      isListening.value = true;
      await _speech.listen(
        onResult: (SpeechRecognitionResult result) {
          recognizedText.value = result.recognizedWords;
          onResult(result.recognizedWords, result.finalResult);
          if (result.finalResult) {
            isListening.value = false;
            soundLevel.value = 0.0;
            onDone?.call();
          }
        },
        onSoundLevelChange: (level) {
          soundLevel.value = level;
        },
        listenOptions: SpeechListenOptions(
          localeId: resolvedLocale,
          listenFor: listenFor,
          pauseFor: pauseFor,
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
        ),
      );
      return true;
    } catch (e) {
      isListening.value = false;
      errorMessage.value = 'Could not listen: $e';
      return false;
    }
  }

  Future<void> stopListening() async {
    try {
      await _speech.stop();
    } catch (_) {}
    isListening.value = false;
    soundLevel.value = 0.0;
  }

  Future<void> cancelListening() async {
    try {
      await _speech.cancel();
    } catch (_) {}
    isListening.value = false;
    soundLevel.value = 0.0;
  }

  void _onSpeechStatus(String status) {
    if (status == SpeechToText.notListeningStatus ||
        status == SpeechToText.doneStatus) {
      isListening.value = false;
      soundLevel.value = 0.0;
    } else if (status == SpeechToText.listeningStatus) {
      isListening.value = true;
    }
  }

  void _onSpeechError(SpeechRecognitionError error) {
    isListening.value = false;
    soundLevel.value = 0.0;
    errorMessage.value = error.errorMsg;
  }

  /// Known loan person names to improve voice matching.
  List<String> get knownLoanPeople {
    if (!Get.isRegistered<LoanController>()) return const [];
    return Get.find<LoanController>()
        .loans
        .map((l) => l.personName)
        .where((n) => n.trim().isNotEmpty)
        .toSet()
        .toList();
  }

  List<Loan> get existingLoans {
    if (!Get.isRegistered<LoanController>()) return const [];
    return Get.find<LoanController>().loans.toList();
  }

  ParsedVoiceCommand parseCommand(String text) {
    return VoiceCommandParser.parse(
      text,
      knownPersonNames: knownLoanPeople,
      existingLoans: existingLoans,
    );
  }

  /// Build spoken confirmation string tailored to the active voice language.
  String buildConfirmationPrompt(ParsedVoiceCommand cmd) {
    final amtStr = cmd.amount != null ? cmd.amount!.toStringAsFixed(0) : '';
    final lang = selectedLocaleId.value;

    switch (cmd.intent) {
      case VoiceIntentType.addExpense:
        final cat = cmd.category ?? 'Other';
        if (lang == 'hi_IN') {
          return '$amtStr रुपये $cat खर्च जोड़ें?';
        }
        if (lang == 'mr_IN') {
          return '$amtStr रुपये $cat खर्च नोंदवायचा का?';
        }
        if (lang == 'gu_IN') {
          return '$amtStr રૂપિયા $cat ખર્ચ ઉમેરવો છે?';
        }
        return 'Add $amtStr rupees expense for $cat?';

      case VoiceIntentType.addIncome:
        final cat = cmd.category ?? 'Other';
        if (lang == 'hi_IN') {
          return '$amtStr रुपये $cat आय जोड़ें?';
        }
        if (lang == 'mr_IN') {
          return '$amtStr रुपये $cat उत्पन्न नोंदवायचे का?';
        }
        if (lang == 'gu_IN') {
          return '$amtStr રૂપિયા $cat આવક ઉમેરવી છે?';
        }
        return 'Add $amtStr rupees income for $cat?';

      case VoiceIntentType.addLoan:
        final person = cmd.personName ?? 'someone';
        final isLent = (cmd.loanType ?? 'lent') == 'lent';
        if (lang == 'hi_IN') {
          return isLent
              ? '$person को $amtStr रुपये उधार दिए, सेव करें?'
              : '$person से $amtStr रुपये उधार लिए, सेव करें?';
        }
        if (lang == 'mr_IN') {
          return isLent
              ? '$person ला $amtStr रुपये उधार दिले, सेव्ह करायचे का?'
              : '$person कडून $amtStr रुपये उधार घेतले, सेव्ह करायचे का?';
        }
        if (lang == 'gu_IN') {
          return isLent
              ? '$person ને $amtStr રૂપિયા ઉધાર આપ્યા, સેવ કરવું છે?'
              : '$person પાસેથી $amtStr રૂપિયા ઉધાર લીધા, સેવ કરવું છે?';
        }
        return isLent
            ? 'Save $amtStr rupees lent to $person?'
            : 'Save $amtStr rupees borrowed from $person?';

      case VoiceIntentType.searchEntries:
      case VoiceIntentType.querySummary:
      case VoiceIntentType.unknown:
        return cmd.rawText;
    }
  }

  /// Execute an Add Expense / Income / Loan command using existing controllers.
  Future<bool> executeAddCommand(ParsedVoiceCommand cmd) async {
    final amount = cmd.amount;
    if (amount == null || amount <= 0) {
      Utils.showSnackbar('Error', 'Please enter a valid amount.');
      return false;
    }

    switch (cmd.intent) {
      case VoiceIntentType.addExpense:
        final expenseCtrl = Get.isRegistered<ExpenseController>()
            ? Get.find<ExpenseController>()
            : Get.put(ExpenseController());
        return expenseCtrl.saveExpenseEntry(
          amount: amount,
          category: cmd.category ?? 'Other',
          description: cmd.description,
          paymentMode: cmd.paymentMode,
          date: cmd.date,
        );

      case VoiceIntentType.addIncome:
        final incomeCtrl = Get.isRegistered<IncomeController>()
            ? Get.find<IncomeController>()
            : Get.put(IncomeController());
        return incomeCtrl.saveIncomeEntry(
          amount: amount,
          category: cmd.category ?? 'Other',
          description: cmd.description,
          paymentMode: cmd.paymentMode,
          date: cmd.date,
        );

      case VoiceIntentType.addLoan:
        final person = (cmd.personName ?? '').trim();
        if (person.isEmpty) {
          Utils.showSnackbar('Error', 'Please speak or enter the person name.');
          return false;
        }
        final userId = Get.isRegistered<AuthService>()
            ? (Get.find<AuthService>().currentUserId ?? '')
            : '';
        final loanCtrl = Get.isRegistered<LoanController>()
            ? Get.find<LoanController>()
            : Get.put(LoanController());

        final loan = Loan(
          id: '',
          userId: userId,
          personName: person,
          amount: amount,
          paidAmount: 0.0.obs,
          status: 'unpaid'.obs,
          date: cmd.date,
          type: cmd.loanType ?? 'lent',
          paymentMode: cmd.paymentMode,
          reason: cmd.description.trim().isEmpty
              ? 'Voice Loan Entry'
              : cmd.description.trim(),
          paymentHistory: <Map<String, dynamic>>[
            {
              'entry_type': 'initial',
              'amount': amount,
              'timestamp': cmd.date,
              'payment_mode': cmd.paymentMode,
              if (cmd.description.trim().isNotEmpty)
                'note': cmd.description.trim(),
            }
          ].obs,
        );
        return loanCtrl.addLoan(loan, navigateAfterSave: false);

      case VoiceIntentType.querySummary:
      case VoiceIntentType.searchEntries:
      case VoiceIntentType.unknown:
        return false;
    }
  }

  /// Answer a spoken financial question from cached/loaded controller data.
  VoiceQueryAnswer answerQuery(ParsedVoiceCommand cmd) {
    final expenses = Get.isRegistered<ExpenseController>()
        ? Get.find<ExpenseController>().expensesList
        : <Map<String, dynamic>>[];
    final incomes = Get.isRegistered<IncomeController>()
        ? Get.find<IncomeController>().incomeList
        : <Map<String, dynamic>>[];
    final loanCtrl = Get.isRegistered<LoanController>()
        ? Get.find<LoanController>()
        : null;

    bool inPeriod(DateTime dt) {
      final now = DateTime.now();
      switch (cmd.period) {
        case VoicePeriod.today:
          return dt.year == now.year &&
              dt.month == now.month &&
              dt.day == now.day;
        case VoicePeriod.thisWeek:
          final start = DateTime(now.year, now.month, now.day)
              .subtract(Duration(days: now.weekday % 7));
          return !dt.isBefore(start);
        case VoicePeriod.thisMonth:
          return dt.year == now.year && dt.month == now.month;
        case VoicePeriod.thisYear:
          return dt.year == now.year;
        case VoicePeriod.all:
          return true;
      }
    }

    final periodLabel = _periodLabel(cmd.period);
    final fmt = NumberFormat('#,##,##0', 'en_IN');

    double periodExpense = 0;
    for (final e in expenses) {
      final d = e['date'];
      if (d is DateTime && inPeriod(d)) {
        periodExpense += (e['amount'] as num?)?.toDouble() ?? 0.0;
      }
    }

    double periodIncome = 0;
    for (final i in incomes) {
      final d = i['date'];
      if (d is DateTime && inPeriod(d)) {
        periodIncome += (i['amount'] as num?)?.toDouble() ?? 0.0;
      }
    }

    final topic = cmd.summaryTopic ?? VoiceSummaryTopic.balance;
    final lang = selectedLocaleId.value;

    switch (topic) {
      case VoiceSummaryTopic.categoryExpense:
        final cat = cmd.category ?? 'Other';
        double catTotal = 0;
        for (final e in expenses) {
          final d = e['date'];
          if (d is DateTime &&
              inPeriod(d) &&
              (e['category'] ?? '').toString().toLowerCase() ==
                  cat.toLowerCase()) {
            catTotal += (e['amount'] as num?)?.toDouble() ?? 0.0;
          }
        }
        final val = '₹${fmt.format(catTotal)}';
        return VoiceQueryAnswer(
          title: '$cat Expense ($periodLabel)',
          primaryValue: val,
          subtitle: 'Tap below to inspect all $cat entries',
          spokenText: lang == 'hi_IN'
              ? '$periodLabel में $cat पर कुल ${catTotal.toStringAsFixed(0)} रुपये खर्च हुए हैं।'
              : 'Total $cat expense for $periodLabel is ${catTotal.toStringAsFixed(0)} rupees.',
          searchQuery: cat,
          ledgerTabHint: 'expense',
        );

      case VoiceSummaryTopic.personLoan:
        final person = cmd.personName ?? '';
        final matchingLoans = (loanCtrl?.loans ?? <Loan>[])
            .where((l) =>
                l.personName.toLowerCase().contains(person.toLowerCase()))
            .toList();
        double lentDue = 0;
        double borrowedDue = 0;
        for (final l in matchingLoans) {
          final rem = (l.amount - l.paidAmount.value).clamp(0.0, l.amount);
          if (l.type == 'lent') {
            lentDue += rem;
          } else {
            borrowedDue += rem;
          }
        }
        final net = lentDue - borrowedDue;
        final val = '₹${fmt.format(net.abs())}';
        final subtitle = matchingLoans.isEmpty
            ? 'No loan records found for $person'
            : (net >= 0
                ? 'You will receive ₹${fmt.format(lentDue)} from $person'
                : 'You owe ₹${fmt.format(borrowedDue)} to $person');
        final spoken = matchingLoans.isEmpty
            ? (lang == 'hi_IN'
                ? '$person का कोई उधार रिकॉर्ड नहीं मिला।'
                : 'No loan records found for $person.')
            : (lang == 'hi_IN'
                ? (net >= 0
                    ? '$person से आपको ${lentDue.toStringAsFixed(0)} रुपये लेने हैं।'
                    : '$person को आपको ${borrowedDue.toStringAsFixed(0)} रुपये देने हैं।')
                : subtitle);
        return VoiceQueryAnswer(
          title: '$person Loan Status',
          primaryValue: val,
          subtitle: subtitle,
          spokenText: spoken,
          searchQuery: person,
          ledgerTabHint: 'loan',
        );

      case VoiceSummaryTopic.expense:
        final val = '₹${fmt.format(periodExpense)}';
        return VoiceQueryAnswer(
          title: 'Total Expense ($periodLabel)',
          primaryValue: val,
          subtitle: 'Income: ₹${fmt.format(periodIncome)}',
          spokenText: lang == 'hi_IN'
              ? '$periodLabel का कुल खर्च ${periodExpense.toStringAsFixed(0)} रुपये है।'
              : 'Your total expense for $periodLabel is ${periodExpense.toStringAsFixed(0)} rupees.',
          ledgerTabHint: 'expense',
        );

      case VoiceSummaryTopic.income:
        final val = '₹${fmt.format(periodIncome)}';
        return VoiceQueryAnswer(
          title: 'Total Income ($periodLabel)',
          primaryValue: val,
          subtitle: 'Expense: ₹${fmt.format(periodExpense)}',
          spokenText: lang == 'hi_IN'
              ? '$periodLabel की कुल आय ${periodIncome.toStringAsFixed(0)} रुपये है।'
              : 'Your total income for $periodLabel is ${periodIncome.toStringAsFixed(0)} rupees.',
          ledgerTabHint: 'expense',
        );

      case VoiceSummaryTopic.lent:
        final totalLent = loanCtrl?.totalLent ?? 0.0;
        return VoiceQueryAnswer(
          title: 'Total Lent (Receivable)',
          primaryValue: '₹${fmt.format(totalLent)}',
          subtitle: 'Money people owe you',
          spokenText: lang == 'hi_IN'
              ? 'आपको कुल ${totalLent.toStringAsFixed(0)} रुपये वापस मिलने बाकी हैं।'
              : 'Total receivable loan amount is ${totalLent.toStringAsFixed(0)} rupees.',
          ledgerTabHint: 'loan',
        );

      case VoiceSummaryTopic.borrowed:
        final totalBorrowed = loanCtrl?.totalBorrowed ?? 0.0;
        return VoiceQueryAnswer(
          title: 'Total Borrowed (Payable)',
          primaryValue: '₹${fmt.format(totalBorrowed)}',
          subtitle: 'Money you owe others',
          spokenText: lang == 'hi_IN'
              ? 'आपको कुल ${totalBorrowed.toStringAsFixed(0)} रुपये चुकाने बाकी हैं।'
              : 'Total borrowed loan amount is ${totalBorrowed.toStringAsFixed(0)} rupees.',
          ledgerTabHint: 'loan',
        );

      case VoiceSummaryTopic.allLoans:
        final totalLent = loanCtrl?.totalLent ?? 0.0;
        final totalBorrowed = loanCtrl?.totalBorrowed ?? 0.0;
        return VoiceQueryAnswer(
          title: 'Loan Summary',
          primaryValue: 'Lent ₹${fmt.format(totalLent)}',
          subtitle: 'Borrowed: ₹${fmt.format(totalBorrowed)}',
          spokenText: lang == 'hi_IN'
              ? 'आपने ${totalLent.toStringAsFixed(0)} रुपये उधार दिए हैं और ${totalBorrowed.toStringAsFixed(0)} रुपये उधार लिए हैं।'
              : 'You have lent ${totalLent.toStringAsFixed(0)} rupees and borrowed ${totalBorrowed.toStringAsFixed(0)} rupees.',
          ledgerTabHint: 'loan',
        );

      case VoiceSummaryTopic.balance:
        final balance = periodIncome - periodExpense;
        return VoiceQueryAnswer(
          title: 'Net Balance ($periodLabel)',
          primaryValue: '₹${fmt.format(balance)}',
          subtitle:
              'Income ₹${fmt.format(periodIncome)}  •  Expense ₹${fmt.format(periodExpense)}',
          spokenText: lang == 'hi_IN'
              ? '$periodLabel में आपकी आय ${periodIncome.toStringAsFixed(0)} रुपये और खर्च ${periodExpense.toStringAsFixed(0)} रुपये है। कुल बैलेंस ${balance.toStringAsFixed(0)} रुपये है।'
              : 'For $periodLabel, your income is ${periodIncome.toStringAsFixed(0)}, expense is ${periodExpense.toStringAsFixed(0)}, and balance is ${balance.toStringAsFixed(0)} rupees.',
          ledgerTabHint: 'expense',
        );
    }
  }

  String _periodLabel(VoicePeriod period) {
    final lang = selectedLocaleId.value;
    switch (period) {
      case VoicePeriod.today:
        return lang == 'hi_IN' ? 'आज' : 'Today';
      case VoicePeriod.thisWeek:
        return lang == 'hi_IN' ? 'इस हफ्ते' : 'This Week';
      case VoicePeriod.thisMonth:
        return lang == 'hi_IN' ? 'इस महीने' : 'This Month';
      case VoicePeriod.thisYear:
        return lang == 'hi_IN' ? 'इस साल' : 'This Year';
      case VoicePeriod.all:
        return lang == 'hi_IN' ? 'कुल' : 'All Time';
    }
  }

  @override
  void onClose() {
    _speech.cancel();
    _tts.stop();
    super.onClose();
  }
}
