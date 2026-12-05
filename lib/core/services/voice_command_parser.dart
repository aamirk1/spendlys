import 'package:spendly/models/loan_modal.dart';

enum VoiceIntentType {
  addExpense,
  addIncome,
  addLoan,
  querySummary,
  searchEntries,
  unknown,
}

enum VoicePeriod {
  today,
  thisWeek,
  thisMonth,
  thisYear,
  all,
}

enum VoiceSummaryTopic {
  balance,
  expense,
  income,
  lent,
  borrowed,
  allLoans,
  categoryExpense,
  personLoan,
}

class ParsedVoiceCommand {
  final String rawText;
  final VoiceIntentType intent;
  final double? amount;
  final String? category;
  final String description;
  final String paymentMode;
  final DateTime date;
  final String? loanType; // 'lent' or 'borrowed'
  final String? personName;
  final VoicePeriod period;
  final VoiceSummaryTopic? summaryTopic;
  final String? searchQuery;
  final String? ledgerTabHint; // 'expense', 'loan', 'business'

  const ParsedVoiceCommand({
    required this.rawText,
    required this.intent,
    this.amount,
    this.category,
    required this.description,
    this.paymentMode = 'Cash',
    required this.date,
    this.loanType,
    this.personName,
    this.period = VoicePeriod.thisMonth,
    this.summaryTopic,
    this.searchQuery,
    this.ledgerTabHint,
  });

  bool get isAddIntent =>
      intent == VoiceIntentType.addExpense ||
      intent == VoiceIntentType.addIncome ||
      intent == VoiceIntentType.addLoan;

  ParsedVoiceCommand copyWith({
    VoiceIntentType? intent,
    double? amount,
    String? category,
    String? description,
    String? paymentMode,
    DateTime? date,
    String? loanType,
    String? personName,
    VoicePeriod? period,
    VoiceSummaryTopic? summaryTopic,
    String? searchQuery,
    String? ledgerTabHint,
  }) {
    return ParsedVoiceCommand(
      rawText: rawText,
      intent: intent ?? this.intent,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      description: description ?? this.description,
      paymentMode: paymentMode ?? this.paymentMode,
      date: date ?? this.date,
      loanType: loanType ?? this.loanType,
      personName: personName ?? this.personName,
      period: period ?? this.period,
      summaryTopic: summaryTopic ?? this.summaryTopic,
      searchQuery: searchQuery ?? this.searchQuery,
      ledgerTabHint: ledgerTabHint ?? this.ledgerTabHint,
    );
  }
}

/// Offline multilingual parser for English, Hinglish, Hindi, Marathi, and Gujarati
/// spoken commands. Converts speech text into structured Expense, Income, Loan,
/// Summary Query, or Search actions.
class VoiceCommandParser {
  static final Map<String, List<String>> _expenseCategoryKeywords = {
    'Food': [
      'food', 'chai', 'tea', 'coffee', 'snacks', 'snack', 'nashta', 'breakfast',
      'lunch', 'dinner', 'khana', 'samosa', 'roti', 'thali', 'biryani', 'pizza',
      'burger', 'mithai', 'sweet', 'paani', 'water', 'juice', 'lassi',
      'खाना', 'चाय', 'कॉफी', 'नाश्ता', 'समोसा', 'भोजन', 'जेवण', 'चहा',
      'ચા', 'નાસ્તો', 'ખાવાનું', 'જમવાનું',
    ],
    'Groceries': [
      'groceries', 'grocery', 'kirana', 'ration', 'sabzi', 'vegetable', 'vegetables',
      'fruit', 'fruits', 'milk', 'doodh', 'dudh', 'atta', 'rice', 'chawal', 'dal',
      'oil', 'tel', 'sugar', 'bread', 'eggs', 'anda',
      'सब्जी', 'दूध', 'किराना', 'राशन', 'फल', 'चावल', 'दाल', 'तेल', 'आटा',
      'किराणा', 'भाजीपाला', 'દૂધ', 'શાકભાજી', 'કરિયાણું',
    ],
    'Transport': [
      'transport', 'auto', 'rickshaw', 'cab', 'taxi', 'uber', 'ola', 'bus',
      'metro', 'train', 'petrol', 'diesel', 'fuel', 'cng', 'parking', 'toll',
      'bike', 'car', 'bhada', 'kiraya',
      'पेट्रोल', 'डीजल', 'ऑटो', 'रिक्शा', 'बस', 'ट्रेन', 'मेट्रो', 'टैक्सी',
      'रिक्षा', 'પેટ્રોલ', 'બસ', 'રિક્ષા',
    ],
    'Travel': [
      'travel', 'flight', 'ticket', 'hotel', 'trip', 'tour', 'yatra', 'safar',
      'यात्रा', 'टिकट', 'होटल', 'प्रवास', 'મુસાફરી',
    ],
    'Bills': [
      'bill', 'bills', 'bijli', 'electricity', 'recharge', 'mobile', 'wifi',
      'internet', 'broadband', 'gas', 'cylinder', 'pani', 'water bill', 'dth',
      'बिल', 'बिजली', 'रिचार्ज', 'गैस', 'सिलेंडर', 'मोबाइल', 'इंटरनेट',
      'वीज', 'પાણી', 'વીજળી', 'બિલ', 'રિચાર્જ',
    ],
    'Rent': [
      'rent', 'kiraya', 'room rent', 'house rent', 'shop rent', 'bhada',
      'किराया', 'मकान किराया', 'भाडे', 'ભાડું',
    ],
    'Medical': [
      'medical', 'medicine', 'dawai', 'dawa', 'doctor', 'hospital', 'clinic',
      'chemist', 'tablet', 'test', 'checkup', 'pharmacy',
      'दवा', 'दवाई', 'डॉक्टर', 'अस्पताल', 'इलाज', 'औषध', 'દવા', 'ડૉક્ટર',
    ],
    'Shopping': [
      'shopping', 'shop', 'market', 'bazar', 'amazon', 'flipkart', 'mall',
      'शॉपिंग', 'बाजार', 'खरीदारी', 'खरेदी', 'ખરીદી',
    ],
    'Clothing': [
      'clothing', 'clothes', 'cloth', 'kapda', 'kapde', 'shirt', 'pant',
      'jeans', 'saree', 'shoes', 'chappal', 'juta',
      'कपड़े', 'कपड़ा', 'जूते', 'चप्पल', 'साड़ी', 'कपडे', 'કપડાં',
    ],
    'Education': [
      'education', 'school', 'college', 'fees', 'fee', 'tuition', 'book',
      'books', 'copy', 'pen', 'notebook', 'exam', 'coaching',
      'फीस', 'स्कूल', 'कॉलेज', 'किताब', 'कॉपी', 'पढ़ाई', 'शाळा', 'ફી', 'શાળા',
    ],
    'Gifts': [
      'gift', 'gifts', 'present', 'shagun', 'tohfa', 'birthday', 'wedding',
      'उपहार', 'गिफ्ट', 'शगुन', 'भेट', 'ભેટ',
    ],
    'Entertainment': [
      'entertainment', 'movie', 'cinema', 'film', 'game', 'games', 'mela',
      'फिल्म', 'सिनेमा', 'मूवी', 'खेल', 'चित्रपट', 'ફિલ્મ',
    ],
    'Personal Care': [
      'salon', 'haircut', 'barber', 'parlour', 'soap', 'shampoo', 'cream',
      'नाई', 'बाल', 'साबुन', 'शैम्पू',
    ],
    'Family': [
      'family', 'ghar', 'home', 'parents', 'maa', 'papa', 'kids', 'bachhe',
      'परिवार', 'घर', 'कुटुंब', 'કુટુંબ',
    ],
    'Subscriptions': [
      'subscription', 'netflix', 'prime', 'hotstar', 'spotify', 'youtube',
    ],
    'Insurance': [
      'insurance', 'bima', 'lic', 'policy', 'premium',
      'बीमा', 'पॉलिसी', 'विमा', 'વીમો',
    ],
    'Utilities': [
      'utilities', 'utility', 'maintenance',
    ],
    'Health': [
      'health', 'gym', 'fitness', 'yoga', 'sehat', 'सेहत', 'आरोग्य',
    ],
    'Work': [
      'work', 'office', 'business expense', 'kaam', 'ऑफिस', 'काम',
    ],
    'Charity': [
      'charity', 'donation', 'daan', 'mandir', 'temple', 'masjid', 'दान', 'દાન',
    ],
  };

  static final Map<String, List<String>> _incomeCategoryKeywords = {
    'Salary': [
      'salary', 'pay', 'payroll', 'vetan', 'tankhah', 'pagar', 'mahenatana',
      'सैलरी', 'वेतन', 'पगार', 'तनख्वाह', 'પગાર',
    ],
    'Sales': [
      'sale', 'sales', 'bikri', 'becha', 'sold', 'customer', 'grahak',
      'बिक्री', 'बेचा', 'विक्री', 'વેચાણ',
    ],
    'Business': [
      'business', 'dukan', 'dukaan', 'shop', 'vyapar', 'dhandha', 'profit',
      'munafa', 'kamai', 'व्यापार', 'धंधा', 'दुकान', 'मुनाफा', 'कमाई',
      'व्यवसाय', 'નફો', 'ધંધો',
    ],
    'Freelance': [
      'freelance', 'project', 'client', 'consult', 'service', 'mazdoori', 'dihadi',
      'मजदूरी', 'दिहाड़ी', 'काम का पैसा', 'મજૂરી',
    ],
    'Rental Income': [
      'rent received', 'kiraya mila', 'rental', 'bhada mila', 'किराया मिला',
      'भाडे मिळाले', 'ભાડું મળ્યું',
    ],
    'Bonus': [
      'bonus', 'incentive', 'reward', 'inam', 'बोनस', 'इनाम', 'બોનસ',
    ],
    'Gift': [
      'gift', 'shagun', 'cashback', 'शगुन मिला', 'गिफ्ट मिला', 'ભેટ',
    ],
    'Refund': [
      'refund', 'wapas mila', 'return', 'रिफंड', 'वापस मिला', 'પરત મળ્યા',
    ],
    'Investment': [
      'investment', 'interest', 'byaj', 'fd', 'mutual fund', 'stock', 'share',
      'ब्याज', 'व्याज', 'વ્યાજ',
    ],
    'Dividend': ['dividend', 'लाभांश'],
    'Loan': ['loan received', 'bank loan'],
  };

  static const List<String> _expenseVerbKeywords = [
    'expense', 'spent', 'spend', 'paid', 'pay', 'bought', 'buy', 'purchase',
    'kharch', 'kharcha', 'karcha', 'lagaya', 'lage', 'kat', 'kata', 'gaya', 'diye',
    'खर्च', 'खर्चा', 'दिए', 'दिया', 'खरीदा', 'लगा', 'कटे', 'गए',
    'खर्च झाले', 'दिला', 'दिले', 'ખર્ચ', 'ખર્ચો', 'આપ્યા', 'ખરીદ્યું',
  ];

  static const List<String> _incomeVerbKeywords = [
    'income', 'earned', 'earn', 'received', 'receive', 'got', 'salary',
    'mila', 'mile', 'mili', 'aaya', 'aaye', 'aayi', 'kamaya', 'kamaye',
    'kamai', 'bikri', 'becha', 'aavak', 'jama', 'credited',
    'मिला', 'मिले', 'मिली', 'आया', 'आए', 'आई', 'कमाया', 'कमाए', 'कमाई',
    'आवक', 'बिक्री', 'जमा', 'मिळाले', 'आले', 'कमावले',
    'મળ્યા', 'મળ્યું', 'આવક', 'કમાયા', 'જમા',
  ];

  static const List<String> _loanKeywords = [
    'loan', 'udhar', 'udhaar', 'udhari', 'karz', 'karza', 'lent', 'lend',
    'borrow', 'borrowed', 'payable', 'receivable',
    'उधार', 'उधारी', 'कर्ज', 'कर्जा', 'देना है', 'लेना है', 'बाकी',
    'उसने', 'उधार घेतले', 'उधार दिले',
    'ઉધાર', 'ઉધારી', 'કરજ', 'લેવાના', 'આપવાના',
  ];

  static const List<String> _borrowedHints = [
    'borrow', 'borrowed', 'liya', 'liye', 'li', 'le liya', 'taken', 'took',
    'from', 'se liya', 'se udhar', 'dena hai',
    'लिया', 'लिए', 'ली', 'से लिया', 'से उधार', 'देना है', 'कर्ज लिया',
    'घेतले', 'घेतला', 'कडून', 'લીધા', 'લીધું', 'પાસેથી',
  ];

  static const List<String> _lentHints = [
    'lent', 'lend', 'diya', 'diye', 'di', 'de diya', 'given', 'gave',
    'to', 'ko diya', 'ko udhar', 'lena hai',
    'दिया', 'दिए', 'दी', 'को दिया', 'को उधार', 'लेना है', 'उधार दिया',
    'दिले', 'दिला', 'ला दिले', 'આપ્યા', 'આપ્યું', 'ને આપ્યા',
  ];

  static const List<String> _questionKeywords = [
    'how much', 'total', 'balance', 'kitna', 'kitne', 'kitni', 'hisab',
    'summary', 'report', 'batao', 'bataiye', 'check', 'status',
    'कितना', 'कितने', 'कितनी', 'हिसाब', 'बैलेंस', 'कुल', 'बताओ', 'बताइए',
    'किती', 'शिल्लक', 'एकूण', 'सांगा',
    'કેટલો', 'કેટલા', 'કેટલી', 'હિસાબ', 'બેલેન્સ', 'કુલ', 'કહો',
  ];

  static const List<String> _searchKeywords = [
    'search', 'find', 'show', 'open', 'list', 'view', 'filter', 'see',
    'dikhao', 'dikhaye', 'dhundo', 'khojo', 'nikalo', 'dekhna',
    'दिखाओ', 'दिखाइए', 'खोजो', 'ढूंढो', 'निकालो', 'देखना',
    'दाखवा', 'शोधा', 'બતાવો', 'શોધો', 'જુઓ',
  ];

  /// Parse raw spoken text into a structured command.
  /// [knownPersonNames] can be passed from [LoanController.loans] for smart matching.
  static ParsedVoiceCommand parse(
    String rawText, {
    List<String> knownPersonNames = const [],
    List<Loan> existingLoans = const [],
  }) {
    final normalized = _normalizeText(rawText);
    final lower = normalized.toLowerCase();

    if (lower.isEmpty) {
      return ParsedVoiceCommand(
        rawText: rawText,
        intent: VoiceIntentType.unknown,
        description: '',
        date: DateTime.now(),
      );
    }

    final amount = _extractAmount(lower);
    final paymentMode = _extractPaymentMode(lower);
    final date = _extractDate(lower);
    final period = _extractPeriod(lower);

    final bool hasQuestionCue = _containsAny(lower, _questionKeywords);
    final bool hasSearchCue = _containsAny(lower, _searchKeywords);
    final bool hasLoanCue = _containsAny(lower, _loanKeywords);
    final bool hasIncomeCue = _containsAny(lower, _incomeVerbKeywords) ||
        _matchCategory(lower, _incomeCategoryKeywords) != null;
    final bool hasExpenseCue = _containsAny(lower, _expenseVerbKeywords) ||
        _matchCategory(lower, _expenseCategoryKeywords) != null;

    // 1) Question / Balance / Summary query (usually has no numeric entry amount,
    //    or asks "kitna", "how much", "total", "balance", "hisab")
    if (hasQuestionCue && amount == null) {
      final topic = _detectSummaryTopic(lower, knownPersonNames);
      final matchedPerson =
          _extractKnownPerson(lower, knownPersonNames, existingLoans);
      final matchedExpCat = _matchCategory(lower, _expenseCategoryKeywords);

      return ParsedVoiceCommand(
        rawText: rawText,
        intent: VoiceIntentType.querySummary,
        description: rawText.trim(),
        date: date,
        period: period,
        summaryTopic: topic,
        personName: matchedPerson,
        category: matchedExpCat,
      );
    }

    // 2) Explicit Search / View intent (with no amount to add)
    if (hasSearchCue && amount == null) {
      final query = _cleanSearchQuery(normalized);
      final tabHint = _detectLedgerTabHint(lower);
      return ParsedVoiceCommand(
        rawText: rawText,
        intent: VoiceIntentType.searchEntries,
        description: rawText.trim(),
        date: date,
        period: period,
        searchQuery: query,
        ledgerTabHint: tabHint,
      );
    }

    // 3) Loan intent (if loan keyword present OR borrowed/lent hints with a person)
    final hasLoanDirectionHint = _containsAny(lower, _lentHints) ||
        _containsAny(lower, _borrowedHints);
    if (hasLoanCue || (amount != null && hasLoanDirectionHint && !hasExpenseCue && !hasIncomeCue)) {
      final loanType = _detectLoanType(lower);
      final person = _extractPersonName(normalized, knownPersonNames, existingLoans);
      final reason = _extractLoanReason(normalized, person);

      if (amount == null && hasSearchCue) {
        return ParsedVoiceCommand(
          rawText: rawText,
          intent: VoiceIntentType.searchEntries,
          description: rawText.trim(),
          date: date,
          searchQuery: person ?? _cleanSearchQuery(normalized),
          ledgerTabHint: 'loan',
        );
      }

      if (amount == null && person != null && !hasQuestionCue) {
        // e.g. "Ramesh udhar" without amount -> search Ramesh's loans
        return ParsedVoiceCommand(
          rawText: rawText,
          intent: VoiceIntentType.searchEntries,
          description: rawText.trim(),
          date: date,
          searchQuery: person,
          personName: person,
          ledgerTabHint: 'loan',
        );
      }

      return ParsedVoiceCommand(
        rawText: rawText,
        intent: VoiceIntentType.addLoan,
        amount: amount,
        loanType: loanType,
        personName: person,
        description: reason,
        paymentMode: paymentMode,
        date: date,
      );
    }

    // 4) Income intent
    // Check if income cues are stronger than expense cues
    final matchedIncomeCat = _matchCategory(lower, _incomeCategoryKeywords);
    final matchedExpenseCat = _matchCategory(lower, _expenseCategoryKeywords);

    if (amount != null &&
        (_containsAny(lower, _incomeVerbKeywords) ||
            (matchedIncomeCat != null && matchedExpenseCat == null))) {
      return ParsedVoiceCommand(
        rawText: rawText,
        intent: VoiceIntentType.addIncome,
        amount: amount,
        category: matchedIncomeCat ?? 'Other',
        description: _cleanEntryDescription(normalized, amount),
        paymentMode: paymentMode,
        date: date,
      );
    }

    // 5) Expense intent (default when user speaks an amount + item/category, e.g. "50 chai" or "200 petrol")
    if (amount != null) {
      return ParsedVoiceCommand(
        rawText: rawText,
        intent: VoiceIntentType.addExpense,
        amount: amount,
        category: matchedExpenseCat ?? 'Other',
        description: _cleanEntryDescription(normalized, amount),
        paymentMode: paymentMode,
        date: date,
      );
    }

    // 6) Fallback: if user spoke a short phrase without an amount (e.g., "Ramesh", "chai", "petrol", "groceries")
    //    treat it as searchEntries!
    final query = _cleanSearchQuery(normalized);
    if (query.isNotEmpty) {
      return ParsedVoiceCommand(
        rawText: rawText,
        intent: VoiceIntentType.searchEntries,
        description: rawText.trim(),
        date: date,
        period: period,
        searchQuery: query,
        ledgerTabHint: _detectLedgerTabHint(lower),
      );
    }

    return ParsedVoiceCommand(
      rawText: rawText,
      intent: VoiceIntentType.unknown,
      description: rawText.trim(),
      date: date,
    );
  }

  /// Convert Devanagari (०-९) and Gujarati (૦-૯) numerals to ASCII 0-9,
  /// and collapse extra whitespace.
  static String _normalizeText(String input) {
    const devanagari = '०१२३४५६७८९';
    const gujarati = '૦૧૨૩૪૫૬૭૮૯';
    final buffer = StringBuffer();

    for (final rune in input.trim().runes) {
      final ch = String.fromCharCode(rune);
      final devIdx = devanagari.indexOf(ch);
      if (devIdx != -1) {
        buffer.write(devIdx);
        continue;
      }
      final gujIdx = gujarati.indexOf(ch);
      if (gujIdx != -1) {
        buffer.write(gujIdx);
        continue;
      }
      buffer.write(ch);
    }

    return buffer.toString().replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static double? _extractAmount(String lower) {
    // Strip formatting commas inside numbers: "1,500" -> "1500"
    final noCommas = lower.replaceAllMapped(
      RegExp(r'(\d),(\d)'),
      (m) => '${m[1]}${m[2]}',
    );

    // Handle multiplier phrases like "5 hazar", "2 thousand", "500 hundred", "1 lakh", "5 सौ", "2 हजार"
    final multiplierMatch = RegExp(
      r'(\d+(?:\.\d+)?)\s*(hazar|hazaar|thousand|k|lakh|lac|crore|sau|hundred|हजार|हज़ार|लाख|सौ|હજાર|લાખ|સો)\b',
      caseSensitive: false,
    ).firstMatch(noCommas);

    if (multiplierMatch != null) {
      final base = double.tryParse(multiplierMatch.group(1) ?? '');
      final unit = (multiplierMatch.group(2) ?? '').toLowerCase();
      if (base != null && base > 0) {
        switch (unit) {
          case 'sau':
          case 'hundred':
          case 'सौ':
          case 'સો':
            return base < 100 ? base * 100 : base;
          case 'hazar':
          case 'hazaar':
          case 'thousand':
          case 'k':
          case 'हजार':
          case 'हज़ार':
          case 'હજાર':
            return base * 1000;
          case 'lakh':
          case 'lac':
          case 'लाख':
          case 'લાખ':
            return base * 100000;
          case 'crore':
            return base * 10000000;
        }
      }
    }

    // Standard numeric match (e.g. "200", "45.50", "₹500")
    final numMatch = RegExp(r'(\d+(?:\.\d{1,2})?)').firstMatch(noCommas);
    if (numMatch != null) {
      final parsed = double.tryParse(numMatch.group(1) ?? '');
      if (parsed != null && parsed > 0) return parsed;
    }

    // Word-number fallback for small spoken numbers (e.g., "sau rupay", "ek hazar", "fifty")
    final wordNumbers = <String, double>{
      'ek': 1, 'एक': 1, 'one': 1,
      'do': 2, 'दो': 2, 'two': 2,
      'teen': 3, 'तीन': 3, 'three': 3,
      'char': 4, 'चार': 4, 'four': 4,
      'panch': 5, 'paanch': 5, 'पांच': 5, 'पाँच': 5, 'five': 5,
      'das': 10, 'दस': 10, 'ten': 10,
      'bees': 20, 'बीस': 20, 'twenty': 20,
      'pachas': 50, 'पचास': 50, 'fifty': 50,
      'sau': 100, 'सौ': 100, 'hundred': 100,
      'hazar': 1000, 'hazaar': 1000, 'हजार': 1000, 'हज़ार': 1000, 'thousand': 1000,
    };

    final tokens = noCommas.split(RegExp(r'\s+'));
    for (int i = 0; i < tokens.length; i++) {
      final val = wordNumbers[tokens[i]];
      if (val != null) {
        if (i + 1 < tokens.length) {
          final next = wordNumbers[tokens[i + 1]];
          if (next != null && next >= 100 && val < 100) {
            return val * next;
          }
        }
        return val;
      }
    }

    return null;
  }

  static String _extractPaymentMode(String lower) {
    if (_containsAny(lower, [
      'upi', 'gpay', 'google pay', 'phonepe', 'phone pe', 'paytm', 'bhim',
      'online', 'qr', 'यूपीआई', 'ऑनलाइन',
    ])) {
      return 'UPI';
    }
    if (_containsAny(lower, [
      'bank', 'transfer', 'neft', 'imps', 'rtgs', 'account', 'बैंक', 'खाते',
    ])) {
      return 'Bank Transfer';
    }
    if (_containsAny(lower, [
      'credit card', 'card', 'debit card', 'कार्ड',
    ])) {
      return 'Credit Card';
    }
    return 'Cash';
  }

  static DateTime _extractDate(String lower) {
    final now = DateTime.now();
    if (_containsAny(lower, [
      'yesterday', 'beeta kal', 'बीता कल', 'गया कल', 'गईकाल', 'ગઈકાલે',
    ])) {
      return now.subtract(const Duration(days: 1));
    }
    return now;
  }

  static VoicePeriod _extractPeriod(String lower) {
    if (_containsAny(lower, ['today', 'aaj', 'आज', 'આજે'])) {
      return VoicePeriod.today;
    }
    if (_containsAny(lower, [
      'week', 'hafta', 'hafte', 'सप्ताह', 'हफ्ते', 'आठवडा', 'અઠવાડિયું',
    ])) {
      return VoicePeriod.thisWeek;
    }
    if (_containsAny(lower, [
      'year', 'saal', 'साल', 'वर्ष', 'વર્ષ',
    ])) {
      return VoicePeriod.thisYear;
    }
    if (_containsAny(lower, [
      'all time', 'overall', 'hamesha', 'सब', 'सगळे', 'બધું',
    ])) {
      return VoicePeriod.all;
    }
    return VoicePeriod.thisMonth;
  }

  static String? _matchCategory(
      String lower, Map<String, List<String>> keywordMap) {
    for (final entry in keywordMap.entries) {
      if (_containsAny(lower, entry.value)) {
        return entry.key;
      }
    }
    return null;
  }

  static String _detectLoanType(String lower) {
    final hasBorrowed = _containsAny(lower, _borrowedHints);
    final hasLent = _containsAny(lower, _lentHints);
    if (hasBorrowed && !hasLent) return 'borrowed';
    if (hasLent && !hasBorrowed) return 'lent';
    // Check order of directional prepositions
    if (RegExp(r'\b(se|from|से|कडून|પાસેથી)\b').hasMatch(lower) &&
        !RegExp(r'\b(ko|to|को|ला|ને)\b').hasMatch(lower)) {
      return 'borrowed';
    }
    return 'lent';
  }

  static String? _extractKnownPerson(
    String lower,
    List<String> knownPersonNames,
    List<Loan> existingLoans,
  ) {
    final candidates = <String>{
      ...knownPersonNames.where((e) => e.trim().isNotEmpty),
      ...existingLoans.map((l) => l.personName).where((e) => e.trim().isNotEmpty),
    };
    for (final name in candidates) {
      if (lower.contains(name.trim().toLowerCase())) {
        return name.trim();
      }
    }
    return null;
  }

  static String? _extractPersonName(
    String normalized,
    List<String> knownPersonNames,
    List<Loan> existingLoans,
  ) {
    final lower = normalized.toLowerCase();
    final known = _extractKnownPerson(lower, knownPersonNames, existingLoans);
    if (known != null) return known;

    // Pattern 1: "<Name> ko/se/ne/la/को/से/ला/ने ..."
    final beforePostposition = RegExp(
      r'^(.+?)\s+(?:ko|se|la|ne|को|से|ला|ने)\b',
      caseSensitive: false,
    ).firstMatch(normalized);
    if (beforePostposition != null) {
      final cleaned = _stripBoilerplateFromName(beforePostposition.group(1)!);
      if (cleaned.isNotEmpty) return _titleCase(cleaned);
    }

    // Pattern 2: "... to/from <Name>"
    final afterPrep = RegExp(
      r'\b(?:to|from)\s+([a-zA-Z\u0900-\u097F\u0A80-\u0AFF]+(?:\s+[a-zA-Z\u0900-\u097F\u0A80-\u0AFF]+)?)',
      caseSensitive: false,
    ).firstMatch(normalized);
    if (afterPrep != null) {
      final cleaned = _stripBoilerplateFromName(afterPrep.group(1)!);
      if (cleaned.isNotEmpty) return _titleCase(cleaned);
    }

    // Pattern 3: "... को/से <Name>" or "<amount> <Name>"
    final words = normalized
        .replaceAll(RegExp(r'\d+(?:\.\d+)?'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    final stopWords = <String>{
      ..._loanKeywords,
      ..._lentHints,
      ..._borrowedHints,
      'rupay', 'rupaye', 'rupees', 'rs', 'inr', 'aaj', 'today', 'kal',
      'रुपये', 'रुपए', 'आज', 'के', 'का', 'की', 'में', 'और', 'cash', 'upi',
      'नकद', 'पैसे', 'paise', 'paisa',
    };

    final remaining = words
        .where((w) => !stopWords.contains(w.toLowerCase()))
        .take(2)
        .toList();

    if (remaining.isNotEmpty) {
      return _titleCase(remaining.join(' '));
    }
    return null;
  }

  static String _stripBoilerplateFromName(String candidate) {
    final dropWords = <String>{
      'aaj', 'maine', 'mene', 'humne', 'today', 'yesterday', 'lent', 'lend',
      'borrow', 'borrowed', 'give', 'gave', 'take', 'took', 'loan', 'udhar',
      'आज', 'मैंने', 'उधार', 'कर्ज', 'मला', 'मी', 'મેં', 'આજે',
    };
    final parts = candidate
        .replaceAll(RegExp(r'\d+(?:\.\d+)?'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && !dropWords.contains(w.toLowerCase()))
        .toList();
    return parts.join(' ').trim();
  }

  static String _extractLoanReason(String normalized, String? personName) {
    var text = normalized;
    if (personName != null && personName.isNotEmpty) {
      text = text.replaceAll(
          RegExp(RegExp.escape(personName), caseSensitive: false), ' ');
    }
    text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    return text.isEmpty ? 'Voice Loan Entry' : text;
  }

  static VoiceSummaryTopic _detectSummaryTopic(
      String lower, List<String> knownPersonNames) {
    for (final name in knownPersonNames) {
      if (name.trim().isNotEmpty && lower.contains(name.trim().toLowerCase())) {
        return VoiceSummaryTopic.personLoan;
      }
    }
    if (_containsAny(lower, ['udhar diya', 'lent', 'lene hai', 'उधार दिया', 'लेने हैं', 'receivable'])) {
      return VoiceSummaryTopic.lent;
    }
    if (_containsAny(lower, ['udhar liya', 'borrowed', 'dene hai', 'उधार लिया', 'देने हैं', 'payable'])) {
      return VoiceSummaryTopic.borrowed;
    }
    if (_containsAny(lower, _loanKeywords)) {
      return VoiceSummaryTopic.allLoans;
    }
    final expCat = _matchCategory(lower, _expenseCategoryKeywords);
    if (expCat != null && _containsAny(lower, ['kharch', 'spent', 'expense', 'खर्च', 'ખર્ચ', 'pe', 'par', 'on'])) {
      return VoiceSummaryTopic.categoryExpense;
    }
    if (_containsAny(lower, [
      'expense', 'kharch', 'kharcha', 'spent', 'खर्च', 'खर्चा', 'ખર્ચ',
    ])) {
      return VoiceSummaryTopic.expense;
    }
    if (_containsAny(lower, [
      'income', 'kamai', 'salary', 'earned', 'aavak', 'कमाई', 'आवक', 'આવક',
    ])) {
      return VoiceSummaryTopic.income;
    }
    return VoiceSummaryTopic.balance;
  }

  static String _detectLedgerTabHint(String lower) {
    if (_containsAny(lower, [
      'loan', 'udhar', 'udhari', 'karz', 'lent', 'borrowed',
      'उधार', 'कर्ज', 'ઉધાર',
    ])) {
      return 'loan';
    }
    if (_containsAny(lower, [
      'invoice', 'bill', 'business', 'customer', 'quotation',
      'बिल', 'इनवॉइस', 'ग्राहक',
    ])) {
      return 'business';
    }
    return 'expense';
  }

  static String _cleanSearchQuery(String normalized) {
    final dropWords = <String>{
      ..._searchKeywords,
      'entry', 'entries', 'record', 'records', 'hisab', 'ka', 'ke', 'ki',
      'wala', 'wale', 'wali', 'for', 'of', 'the', 'my', 'all', 'expense',
      'expenses', 'income', 'loan', 'loans', 'in', 'me', 'mein',
      'का', 'के', 'की', 'वाला', 'में', 'हिसाब', 'सभी', 'एंट्री',
      'चा', 'ची', 'चे', 'माझा', 'નું', 'ના', 'ની',
    };
    final tokens = normalized
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && !dropWords.contains(w.toLowerCase()))
        .toList();
    return tokens.join(' ').trim();
  }

  static String _cleanEntryDescription(String normalized, double amount) {
    final amountIntStr = amount.toInt().toString();
    final dropWords = <String>{
      'rupay', 'rupaye', 'rupees', 'rupee', 'rs', 'inr', 'ka', 'ke', 'ki',
      'ko', 'me', 'mein', 'pe', 'par', 'for', 'on', 'aaj', 'today', 'cash',
      'upi', 'spent', 'paid', 'received', 'got', 'mila', 'mile', 'mili',
      'kharch', 'kharcha', 'hua', 'hue', 'diye', 'diya',
      'रुपये', 'रुपए', 'रु', 'का', 'के', 'की', 'में', 'पर', 'आज', 'खर्च',
      'खर्चा', 'हुआ', 'मिला', 'मिले', 'दिए', 'दिया', '₹',
      'रुपयां', 'રૂપિયા', 'ખર્ચ',
    };
    final tokens = normalized
        .replaceAll('₹', ' ')
        .split(RegExp(r'\s+'))
        .where((w) {
          final lw = w.toLowerCase();
          if (lw.isEmpty) return false;
          if (lw == amountIntStr || lw == amount.toString()) return false;
          if (dropWords.contains(lw)) return false;
          return true;
        })
        .toList();

    final cleaned = tokens.join(' ').trim();
    if (cleaned.isEmpty) return normalized;
    return _titleCase(cleaned);
  }

  static bool _containsAny(String text, List<String> keywords) {
    for (final kw in keywords) {
      if (kw.isEmpty) continue;
      final isAscii = RegExp(r'^[a-z0-9\s]+$').hasMatch(kw);
      if (isAscii) {
        final pattern = RegExp(r'(?:^|\b)' + RegExp.escape(kw) + r'(?:\b|$)');
        if (pattern.hasMatch(text)) return true;
      } else {
        if (text.contains(kw)) return true;
      }
    }
    return false;
  }

  static String _titleCase(String s) {
    if (s.trim().isEmpty) return '';
    return s
        .trim()
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty
            ? ''
            : '${w[0].toUpperCase()}${w.length > 1 ? w.substring(1) : ''}')
        .join(' ');
  }
}
