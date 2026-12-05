import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:spendly/controllers/expenseController.dart';
import 'package:spendly/controllers/incomeController.dart';
import 'package:spendly/controllers/ledger_controller.dart';
import 'package:spendly/controllers/loan_controller.dart';
import 'package:spendly/core/services/voice_assistant_service.dart';
import 'package:spendly/core/services/voice_command_parser.dart';
import 'package:spendly/res/routes/routes_name.dart';

/// Global Voice Assistant bottom sheet for adding Expense, Income, Loan,
/// asking balance/spending questions, and searching entries via microphone.
class VoiceAssistantSheet extends StatefulWidget {
  final ValueChanged<int>? onSwitchTab;

  const VoiceAssistantSheet({super.key, this.onSwitchTab});

  static Future<void> show(
    BuildContext context, {
    ValueChanged<int>? onSwitchTab,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => VoiceAssistantSheet(onSwitchTab: onSwitchTab),
    );
  }

  @override
  State<VoiceAssistantSheet> createState() => _VoiceAssistantSheetState();
}

class _VoiceAssistantSheetState extends State<VoiceAssistantSheet> {
  late final VoiceAssistantService _voiceSvc;
  final TextEditingController _transcriptCtrl = TextEditingController();
  final TextEditingController _amountCtrl = TextEditingController();
  final TextEditingController _personCtrl = TextEditingController();
  final TextEditingController _noteCtrl = TextEditingController();

  ParsedVoiceCommand? _parsed;
  VoiceQueryAnswer? _queryAnswer;
  bool _isSaving = false;
  bool _hasProcessedCurrentListen = false;

  @override
  void initState() {
    super.initState();
    _voiceSvc = Get.isRegistered<VoiceAssistantService>()
        ? Get.find<VoiceAssistantService>()
        : Get.put(VoiceAssistantService());
    WidgetsBinding.instance.addPostFrameCallback((_) => _startListening());
  }

  @override
  void dispose() {
    _voiceSvc.cancelListening();
    _voiceSvc.stopSpeaking();
    _transcriptCtrl.dispose();
    _amountCtrl.dispose();
    _personCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _startListening() async {
    _hasProcessedCurrentListen = false;
    setState(() {
      _parsed = null;
      _queryAnswer = null;
      _transcriptCtrl.clear();
    });

    await _voiceSvc.startListening(
      listenFor: const Duration(seconds: 25),
      pauseFor: const Duration(seconds: 3),
      onResult: (text, isFinal) {
        if (!mounted) return;
        _transcriptCtrl.text = text;
        _transcriptCtrl.selection = TextSelection.fromPosition(
          TextPosition(offset: text.length),
        );
        setState(() {});
        if (isFinal && text.trim().isNotEmpty && !_hasProcessedCurrentListen) {
          _hasProcessedCurrentListen = true;
          _processSpokenText(text, speakBack: true);
        }
      },
    );
  }

  void _processSpokenText(String rawText, {bool speakBack = true}) {
    final trimmed = rawText.trim();
    if (trimmed.isEmpty) return;

    final cmd = _voiceSvc.parseCommand(trimmed);
    setState(() {
      _parsed = cmd;
      _queryAnswer = null;
      _amountCtrl.text =
          cmd.amount != null ? cmd.amount!.toStringAsFixed(0) : '';
      _personCtrl.text = cmd.personName ?? '';
      _noteCtrl.text = cmd.description;
    });

    if (cmd.isAddIntent && speakBack) {
      final prompt = _voiceSvc.buildConfirmationPrompt(cmd);
      _voiceSvc.speak(prompt);
    } else if (cmd.intent == VoiceIntentType.querySummary) {
      final answer = _voiceSvc.answerQuery(cmd);
      setState(() => _queryAnswer = answer);
      if (speakBack) {
        _voiceSvc.speak(answer.spokenText);
      }
    } else if (cmd.intent == VoiceIntentType.searchEntries && speakBack) {
      final q = cmd.searchQuery ?? trimmed;
      final lang = _voiceSvc.selectedLocaleId.value;
      _voiceSvc.speak(
        lang == 'hi_IN' ? '$q की एंट्री खोज रहे हैं।' : 'Searching for $q.',
      );
    }
  }

  void _switchAddType({
    required VoiceIntentType intent,
    String? loanType,
  }) {
    final current = _parsed;
    if (current == null) return;
    final updated = current.copyWith(
      intent: intent,
      loanType: loanType,
      category: intent == VoiceIntentType.addIncome
          ? (_isValidIncomeCat(current.category) ? current.category : 'Other')
          : (_isValidExpenseCat(current.category) ? current.category : 'Other'),
    );
    setState(() => _parsed = updated);
  }

  bool _isValidExpenseCat(String? cat) {
    if (cat == null || !Get.isRegistered<ExpenseController>()) return false;
    return Get.find<ExpenseController>()
        .expenseCategories
        .any((c) => c['name'] == cat);
  }

  bool _isValidIncomeCat(String? cat) {
    if (cat == null || !Get.isRegistered<IncomeController>()) return false;
    return Get.find<IncomeController>()
        .incomeCategories
        .any((c) => c['name'] == cat);
  }

  Future<void> _saveCurrentEntry() async {
    final cmd = _parsed;
    if (cmd == null || _isSaving) return;

    final amount = double.tryParse(_amountCtrl.text.trim());
    if (amount == null || amount <= 0) {
      Get.snackbar('Amount Needed', 'Please speak or enter a valid amount.',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }

    if (cmd.intent == VoiceIntentType.addLoan &&
        _personCtrl.text.trim().isEmpty) {
      Get.snackbar('Name Needed', 'Please enter the person name for the loan.',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }

    final finalCmd = cmd.copyWith(
      amount: amount,
      personName: _personCtrl.text.trim(),
      description: _noteCtrl.text.trim(),
    );

    setState(() => _isSaving = true);
    final ok = await _voiceSvc.executeAddCommand(finalCmd);
    if (!mounted) return;
    setState(() => _isSaving = false);

    if (ok) {
      final lang = _voiceSvc.selectedLocaleId.value;
      await _voiceSvc.speak(
        lang == 'hi_IN' ? 'एंट्री सेव हो गई।' : 'Entry saved.',
      );
      if (mounted) Navigator.of(context).pop();
    }
  }

  void _openLedgerSearch({String? query, String tabHint = 'expense'}) {
    final ledgerCtrl = Get.isRegistered<LedgerController>()
        ? Get.find<LedgerController>()
        : Get.put(LedgerController());

    switch (tabHint) {
      case 'loan':
        ledgerCtrl.setType(LedgerType.loan);
        break;
      case 'business':
        ledgerCtrl.setType(LedgerType.business);
        break;
      default:
        ledgerCtrl.setType(LedgerType.expense);
        break;
    }
    ledgerCtrl.searchQuery.value = (query ?? '').trim();

    Navigator.of(context).pop();
    if (widget.onSwitchTab != null) {
      widget.onSwitchTab!(2); // Ledger tab in HomeScreen
    } else {
      Get.offAllNamed(RoutesName.homeView, arguments: {'index': 2});
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      top: false,
      child: Container(
        margin: EdgeInsets.only(bottom: bottomInset),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 12),
              _buildHeader(theme),
              const SizedBox(height: 10),
              _buildLanguageChips(isDark),
              const SizedBox(height: 16),
              _buildMicSection(theme),
              const SizedBox(height: 14),
              _buildTranscriptBox(theme, isDark),
              const SizedBox(height: 14),
              if (_parsed == null)
                _buildExamplesSection(isDark)
              else if (_parsed!.isAddIntent)
                _buildAddConfirmationCard(theme, isDark)
              else if (_queryAnswer != null)
                _buildQueryAnswerCard(theme, isDark)
              else
                _buildSearchPreviewCard(theme, isDark),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFF5F33E1).withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.record_voice_over_rounded,
            color: Color(0xFF5F33E1),
            size: 20,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bolkar Entry & Search',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: theme.textTheme.titleLarge?.color,
                ),
              ),
              Text(
                'Speak to add Expense, Income, Loan, or Ask',
                style: TextStyle(
                  fontSize: 11.5,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
        ),
        Obx(() {
          if (!_voiceSvc.isSpeaking.value) return const SizedBox.shrink();
          return IconButton(
            tooltip: 'Stop Voice',
            icon: const Icon(Icons.volume_off_rounded, color: Colors.redAccent),
            onPressed: () => _voiceSvc.stopSpeaking(),
          );
        }),
        IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _buildLanguageChips(bool isDark) {
    return Obx(() {
      final activeLocale = _voiceSvc.selectedLocaleId.value;
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: VoiceAssistantService.supportedVoiceLanguages.map((lang) {
            final selected = lang.localeId == activeLocale;
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(
                  lang.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: selected
                        ? Colors.white
                        : (isDark ? Colors.white70 : Colors.black87),
                  ),
                ),
                selected: selected,
                selectedColor: const Color(0xFF5F33E1),
                onSelected: (_) async {
                  _voiceSvc.setVoiceLocale(lang.localeId);
                  if (_voiceSvc.isListening.value) {
                    await _voiceSvc.cancelListening();
                    _startListening();
                  }
                },
              ),
            );
          }).toList(),
        ),
      );
    });
  }

  Widget _buildMicSection(ThemeData theme) {
    return Obx(() {
      final listening = _voiceSvc.isListening.value;
      final level = _voiceSvc.soundLevel.value.clamp(0.0, 10.0) / 10.0;
      return Column(
        children: [
          GestureDetector(
            onTap: () {
              if (listening) {
                _voiceSvc.stopListening();
                if (_transcriptCtrl.text.trim().isNotEmpty &&
                    !_hasProcessedCurrentListen) {
                  _hasProcessedCurrentListen = true;
                  _processSpokenText(_transcriptCtrl.text, speakBack: true);
                }
              } else {
                _startListening();
              }
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              width: 88 + (listening ? level * 18 : 0),
              height: 88 + (listening ? level * 18 : 0),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: listening
                    ? Colors.redAccent.withValues(alpha: 0.14)
                    : const Color(0xFF5F33E1).withValues(alpha: 0.12),
              ),
              child: Center(
                child: Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: listening
                          ? [Colors.redAccent, Colors.deepOrange]
                          : [const Color(0xFF5F33E1), const Color(0xFF1E60E6)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: (listening
                                ? Colors.redAccent
                                : const Color(0xFF5F33E1))
                            .withValues(alpha: 0.35),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Icon(
                    listening ? Icons.stop_rounded : Icons.mic_rounded,
                    color: Colors.white,
                    size: 32,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            listening
                ? 'Listening... Speak now (tap to stop)'
                : (_voiceSvc.errorMessage.value.isNotEmpty
                    ? 'Tap mic to speak or type below'
                    : 'Tap mic to speak again'),
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: listening ? Colors.redAccent : Colors.grey.shade600,
            ),
          ),
        ],
      );
    });
  }

  Widget _buildTranscriptBox(ThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _transcriptCtrl,
              maxLines: 2,
              minLines: 1,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: theme.textTheme.bodyLarge?.color,
              ),
              decoration: InputDecoration(
                hintText: 'e.g. "200 rupay chai" or "Raju ko 500 udhar diya"',
                hintStyle: TextStyle(
                  fontSize: 12.5,
                  color: Colors.grey.shade500,
                  fontWeight: FontWeight.normal,
                ),
                border: InputBorder.none,
              ),
              onSubmitted: (val) => _processSpokenText(val, speakBack: true),
            ),
          ),
          IconButton(
            tooltip: 'Understand text',
            icon: const Icon(
              Icons.arrow_circle_right_rounded,
              color: Color(0xFF5F33E1),
              size: 28,
            ),
            onPressed: () =>
                _processSpokenText(_transcriptCtrl.text, speakBack: true),
          ),
        ],
      ),
    );
  }

  Widget _buildExamplesSection(bool isDark) {
    final examples = <Map<String, dynamic>>[
      {
        'icon': Icons.fastfood_rounded,
        'color': Colors.redAccent,
        'label': 'Expense',
        'sample': '200 rupay chai nasta',
      },
      {
        'icon': Icons.south_west_rounded,
        'color': const Color(0xFF16A34A),
        'label': 'Income',
        'sample': '5000 salary mila',
      },
      {
        'icon': Icons.handshake_rounded,
        'color': const Color(0xFF0284C7),
        'label': 'Loan',
        'sample': 'Raju ko 500 udhar diya',
      },
      {
        'icon': Icons.analytics_rounded,
        'color': const Color(0xFF5F33E1),
        'label': 'Ask',
        'sample': 'Is mahine ka kharch kitna hai',
      },
      {
        'icon': Icons.search_rounded,
        'color': Colors.orange,
        'label': 'Search',
        'sample': 'Raju dikhao',
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Try saying (or tap an example):',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: examples.map((ex) {
            final Color color = ex['color'] as Color;
            return InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async {
                await _voiceSvc.cancelListening();
                final sample = ex['sample'] as String;
                _transcriptCtrl.text = sample;
                _processSpokenText(sample, speakBack: true);
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: isDark ? 0.16 : 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: color.withValues(alpha: 0.25)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(ex['icon'] as IconData, color: color, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      '"${ex['sample']}"',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: isDark ? Colors.white : Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildAddConfirmationCard(ThemeData theme, bool isDark) {
    final cmd = _parsed!;
    final isExpense = cmd.intent == VoiceIntentType.addExpense;
    final isIncome = cmd.intent == VoiceIntentType.addIncome;
    final isLoan = cmd.intent == VoiceIntentType.addLoan;
    final isLent = (cmd.loanType ?? 'lent') == 'lent';

    final Color accent = isExpense
        ? Colors.redAccent
        : (isIncome
            ? const Color(0xFF16A34A)
            : (isLent ? const Color(0xFF0284C7) : const Color(0xFF5F33E1)));

    final String title = isExpense
        ? 'Add Expense'
        : (isIncome
            ? 'Add Income'
            : (isLent ? 'Loan Given (Lent)' : 'Loan Taken (Borrowed)'));

    final IconData badgeIcon = isExpense
        ? Icons.north_east_rounded
        : (isIncome ? Icons.south_west_rounded : Icons.handshake_rounded);

    final categories = isIncome
        ? (Get.isRegistered<IncomeController>()
            ? Get.find<IncomeController>().incomeCategories
            : <Map<String, dynamic>>[])
        : (Get.isRegistered<ExpenseController>()
            ? Get.find<ExpenseController>().expenseCategories
            : <Map<String, dynamic>>[]);

    final catNames = categories.map((c) => c['name'].toString()).toList();
    if (catNames.isEmpty) catNames.add('Other');
    final activeCategory =
        catNames.contains(cmd.category) ? cmd.category! : catNames.first;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: isDark ? 0.14 : 0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: accent,
                child: Icon(badgeIcon, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: accent,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Hear confirmation again',
                icon: Icon(Icons.volume_up_rounded, color: accent),
                onPressed: () =>
                    _voiceSvc.speak(_voiceSvc.buildConfirmationPrompt(cmd)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Quick 1-tap Type Switcher for easy correction
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _typePill(
                  label: 'Expense',
                  selected: isExpense,
                  color: Colors.redAccent,
                  onTap: () => _switchAddType(intent: VoiceIntentType.addExpense),
                ),
                const SizedBox(width: 6),
                _typePill(
                  label: 'Income',
                  selected: isIncome,
                  color: const Color(0xFF16A34A),
                  onTap: () => _switchAddType(intent: VoiceIntentType.addIncome),
                ),
                const SizedBox(width: 6),
                _typePill(
                  label: 'Lent',
                  selected: isLoan && isLent,
                  color: const Color(0xFF0284C7),
                  onTap: () => _switchAddType(
                      intent: VoiceIntentType.addLoan, loanType: 'lent'),
                ),
                const SizedBox(width: 6),
                _typePill(
                  label: 'Borrowed',
                  selected: isLoan && !isLent,
                  color: const Color(0xFF5F33E1),
                  onTap: () => _switchAddType(
                      intent: VoiceIntentType.addLoan, loanType: 'borrowed'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _amountCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: accent,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Amount (₹)',
                    prefixText: '₹ ',
                    filled: true,
                    fillColor: theme.cardColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 3,
                child: isLoan
                    ? TextField(
                        controller: _personCtrl,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                        decoration: InputDecoration(
                          labelText: 'Person Name',
                          filled: true,
                          fillColor: theme.cardColor,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      )
                    : DropdownButtonFormField<String>(
                        initialValue: activeCategory,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Category',
                          filled: true,
                          fillColor: theme.cardColor,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        items: catNames
                            .map((name) => DropdownMenuItem(
                                  value: name,
                                  child: Text(
                                    name,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ))
                            .toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setState(() => _parsed = cmd.copyWith(category: val));
                          }
                        },
                      ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: cmd.paymentMode,
                  decoration: InputDecoration(
                    labelText: 'Payment Mode',
                    filled: true,
                    fillColor: theme.cardColor,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: const ['Cash', 'UPI', 'Bank Transfer', 'Credit Card', 'Other']
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() => _parsed = cmd.copyWith(paymentMode: val));
                    }
                  },
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  DateFormat('dd MMM').format(cmd.date),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _noteCtrl,
            decoration: InputDecoration(
              labelText: isLoan ? 'Reason / Note' : 'Description',
              filled: true,
              fillColor: theme.cardColor,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _isSaving ? null : _startListening,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: const Icon(Icons.mic_rounded, size: 18),
                  label: const Text('Speak Again'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: ElevatedButton.icon(
                  onPressed: _isSaving ? null : _saveCurrentEntry,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.check_circle_rounded, size: 20),
                  label: Text(
                    _isSaving ? 'Saving...' : 'Confirm & Save',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _typePill({
    required String label,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? color : color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: selected ? Colors.white : color,
          ),
        ),
      ),
    );
  }

  Widget _buildQueryAnswerCard(ThemeData theme, bool isDark) {
    final ans = _queryAnswer!;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF5F33E1).withValues(alpha: isDark ? 0.25 : 0.1),
            const Color(0xFF1E60E6).withValues(alpha: isDark ? 0.18 : 0.06),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF5F33E1).withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.insights_rounded, color: Color(0xFF5F33E1)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ans.title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: theme.textTheme.titleMedium?.color,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Listen again',
                icon: const Icon(Icons.volume_up_rounded,
                    color: Color(0xFF5F33E1)),
                onPressed: () => _voiceSvc.speak(ans.spokenText),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            ans.primaryValue,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Color(0xFF5F33E1),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            ans.subtitle,
            style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _startListening,
                  icon: const Icon(Icons.mic_rounded, size: 18),
                  label: const Text('Ask Another'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5F33E1),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _openLedgerSearch(
                    query: ans.searchQuery,
                    tabHint: ans.ledgerTabHint,
                  ),
                  icon: const Icon(Icons.list_alt_rounded, size: 18),
                  label: const Text('View Entries'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchPreviewCard(ThemeData theme, bool isDark) {
    final cmd = _parsed!;
    final query = (cmd.searchQuery ?? cmd.rawText).trim();
    final qLower = query.toLowerCase();

    final expMatches = Get.isRegistered<ExpenseController>()
        ? Get.find<ExpenseController>().expensesList.where((e) {
            final d = (e['description'] ?? '').toString().toLowerCase();
            final c = (e['category'] ?? '').toString().toLowerCase();
            return d.contains(qLower) || c.contains(qLower);
          }).length
        : 0;
    final incMatches = Get.isRegistered<IncomeController>()
        ? Get.find<IncomeController>().incomeList.where((i) {
            final d = (i['description'] ?? '').toString().toLowerCase();
            final c = (i['category'] ?? '').toString().toLowerCase();
            return d.contains(qLower) || c.contains(qLower);
          }).length
        : 0;
    final loanMatches = Get.isRegistered<LoanController>()
        ? Get.find<LoanController>().loans.where((l) {
            return l.personName.toLowerCase().contains(qLower) ||
                (l.reason?.toLowerCase().contains(qLower) ?? false);
          }).length
        : 0;

    final tabHint = cmd.ledgerTabHint ??
        (loanMatches > 0 && (expMatches + incMatches) == 0
            ? 'loan'
            : 'expense');

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withValues(alpha: 0.06)
            : Colors.orange.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.orange.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.search_rounded, color: Colors.orange),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Search "$query"',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: theme.textTheme.titleMedium?.color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Found: $expMatches Expenses • $incMatches Incomes • $loanMatches Loans',
            style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF5F33E1),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              onPressed: () => _openLedgerSearch(
                query: query,
                tabHint: tabHint,
              ),
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text(
                'Show Matching Entries in Ledger',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _parsed = ParsedVoiceCommand(
                        rawText: cmd.rawText,
                        intent: VoiceIntentType.addExpense,
                        category: 'Other',
                        description: query,
                        date: DateTime.now(),
                      );
                    });
                  },
                  child: const Text('Add as Expense'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _parsed = ParsedVoiceCommand(
                        rawText: cmd.rawText,
                        intent: VoiceIntentType.addIncome,
                        category: 'Other',
                        description: query,
                        date: DateTime.now(),
                      );
                    });
                  },
                  child: const Text('Add as Income'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
