// ignore_for_file: must_call_super

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:spendly/controllers/expenseController.dart';
import 'package:spendly/controllers/incomeController.dart';
import 'package:spendly/controllers/loan_controller.dart';
import 'package:spendly/core/services/notification_service.dart';
import 'package:spendly/core/services/voice_assistant_service.dart';
import 'package:spendly/core/services/voice_command_parser.dart';
import 'package:spendly/models/loan_modal.dart';
import 'package:spendly/models/myuser.dart';
import 'package:spendly/models/notification_model.dart';
import 'package:spendly/screens/home/widgets/home_app_bar.dart';
import 'package:spendly/widgets/voice_search_mic_button.dart';

class _StubExpenseController extends ExpenseController {
  @override
  void onInit() {}

  @override
  Future<void> fetchExpenses({bool forceRefresh = false}) async {}
}

class _StubIncomeController extends IncomeController {
  @override
  void onInit() {}

  @override
  Future<void> fetchIncomes({bool forceRefresh = false}) async {}
}

class _StubLoanController extends LoanController {
  @override
  void onInit() {}

  @override
  Future<void> fetchLoans({bool forceRefresh = false}) async {}
}

class _StubNotificationService extends GetxService
    implements NotificationService {
  @override
  final RxList<NotificationModel> notifications = <NotificationModel>[].obs;

  @override
  int get unreadCount => notifications.length;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('VoiceCommandParser', () {
    test('parses Hinglish expense with category and payment mode', () {
      final cmd = VoiceCommandParser.parse('200 rupay chai upi se');
      expect(cmd.intent, VoiceIntentType.addExpense);
      expect(cmd.amount, 200);
      expect(cmd.category, 'Food');
      expect(cmd.paymentMode, 'UPI');
    });

    test('parses Hindi Devanagari numerals and multiplier words', () {
      final cmd1 = VoiceCommandParser.parse('५०० रुपये सब्जी नकद');
      expect(cmd1.intent, VoiceIntentType.addExpense);
      expect(cmd1.amount, 500);
      expect(cmd1.category, 'Groceries');
      expect(cmd1.paymentMode, 'Cash');

      final cmd2 = VoiceCommandParser.parse('2 hazar petrol');
      expect(cmd2.intent, VoiceIntentType.addExpense);
      expect(cmd2.amount, 2000);
      expect(cmd2.category, 'Transport');
    });

    test('parses Gujarati and Marathi expense commands', () {
      final gu = VoiceCommandParser.parse('૧૫૦ રૂપિયા ચા');
      expect(gu.intent, VoiceIntentType.addExpense);
      expect(gu.amount, 150);
      expect(gu.category, 'Food');

      final mr = VoiceCommandParser.parse('रिक्षा 80 रुपये खर्च');
      expect(mr.intent, VoiceIntentType.addExpense);
      expect(mr.amount, 80);
      expect(mr.category, 'Transport');
    });

    test('parses income commands in Hinglish and Hindi', () {
      final inc1 = VoiceCommandParser.parse('15000 salary mila bank transfer');
      expect(inc1.intent, VoiceIntentType.addIncome);
      expect(inc1.amount, 15000);
      expect(inc1.category, 'Salary');
      expect(inc1.paymentMode, 'Bank Transfer');

      final inc2 = VoiceCommandParser.parse('800 बिक्री हुई');
      expect(inc2.intent, VoiceIntentType.addIncome);
      expect(inc2.amount, 800);
      expect(inc2.category, 'Sales');
    });

    test('parses lent and borrowed loans accurately', () {
      final lent = VoiceCommandParser.parse('Raju ko 500 udhar diya');
      expect(lent.intent, VoiceIntentType.addLoan);
      expect(lent.loanType, 'lent');
      expect(lent.amount, 500);
      expect(lent.personName, 'Raju');

      final borrowed = VoiceCommandParser.parse('Amit se 1000 udhar liya');
      expect(borrowed.intent, VoiceIntentType.addLoan);
      expect(borrowed.loanType, 'borrowed');
      expect(borrowed.amount, 1000);
      expect(borrowed.personName, 'Amit');
    });

    test('matches existing loan person names cleanly', () {
      final existing = [
        Loan(
          id: '1',
          userId: 'u1',
          personName: 'Ramesh Verma',
          amount: 1000,
          paidAmount: 0.0.obs,
          status: 'unpaid'.obs,
          date: DateTime.now(),
          type: 'lent',
        ),
      ];
      final cmd = VoiceCommandParser.parse(
        'Ramesh Verma ko 300 udhar diya',
        existingLoans: existing,
      );
      expect(cmd.intent, VoiceIntentType.addLoan);
      expect(cmd.personName, 'Ramesh Verma');
      expect(cmd.amount, 300);
    });

    test('parses summary questions with period and topic', () {
      final q1 = VoiceCommandParser.parse('Is mahine ka kharch kitna hai');
      expect(q1.intent, VoiceIntentType.querySummary);
      expect(q1.summaryTopic, VoiceSummaryTopic.expense);
      expect(q1.period, VoicePeriod.thisMonth);

      final q2 = VoiceCommandParser.parse('Aaj ka balance batao');
      expect(q2.intent, VoiceIntentType.querySummary);
      expect(q2.summaryTopic, VoiceSummaryTopic.balance);
      expect(q2.period, VoicePeriod.today);

      final q3 = VoiceCommandParser.parse(
        'Ramesh ka hisab kitna hai',
        knownPersonNames: ['Ramesh'],
      );
      expect(q3.intent, VoiceIntentType.querySummary);
      expect(q3.summaryTopic, VoiceSummaryTopic.personLoan);
      expect(q3.personName, 'Ramesh');
    });

    test('parses search queries and bare keywords', () {
      final s1 = VoiceCommandParser.parse('Raju ka loan dikhao');
      expect(s1.intent, VoiceIntentType.searchEntries);
      expect(s1.ledgerTabHint, 'loan');
      expect(s1.searchQuery, 'Raju');

      final s2 = VoiceCommandParser.parse('petrol');
      expect(s2.intent, VoiceIntentType.searchEntries);
      expect(s2.searchQuery, 'petrol');
    });
  });

  testWidgets('VoiceSearchMicButton renders mic icon',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: VoiceSearchMicButton(
            onSearchText: (_) {},
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
  });

  testWidgets('HomeAppBar renders Voice Assistant mic button and triggers tap',
      (WidgetTester tester) async {
    Get.testMode = true;
    Get.reset();
    Get.put<NotificationService>(_StubNotificationService());

    bool tapped = false;
    final user = MyUser(
      userId: 'u1',
      email: 'u1@example.com',
      name: 'Ramesh',
      phoneNumber: '9999999999',
      lastLogin: Timestamp.now(),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        home: Scaffold(
          body: HomeAppBar(
            myUser: user,
            onVoiceTap: () => tapped = true,
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.mic_rounded), findsOneWidget);
    await tester.tap(find.byIcon(Icons.mic_rounded));
    expect(tapped, isTrue);
    Get.reset();
  });

  test('VoiceAssistantService.answerQuery computes totals cleanly', () {
    Get.testMode = true;
    Get.reset();

    final expCtrl =
        Get.put<ExpenseController>(_StubExpenseController()) as _StubExpenseController;
    final incCtrl =
        Get.put<IncomeController>(_StubIncomeController()) as _StubIncomeController;
    final loanCtrl =
        Get.put<LoanController>(_StubLoanController()) as _StubLoanController;

    final now = DateTime.now();
    expCtrl.expensesList.assignAll([
      {
        'id': 'e1',
        'amount': 250.0,
        'category': 'Food',
        'description': 'Chai',
        'date': now,
        'payment_mode': 'Cash',
      },
    ]);
    incCtrl.incomeList.assignAll([
      {
        'id': 'i1',
        'amount': 1000.0,
        'category': 'Salary',
        'description': 'Salary',
        'date': now,
        'payment_mode': 'UPI',
      },
    ]);
    loanCtrl.loans.assignAll([
      Loan(
        id: 'l1',
        userId: 'u1',
        personName: 'Ramesh',
        amount: 500.0,
        paidAmount: 100.0.obs,
        status: 'partially paid'.obs,
        date: now,
        type: 'lent',
      ),
    ]);

    final svc = VoiceAssistantService();
    svc.selectedLocaleId.value = 'en_IN';

    final balAns = svc.answerQuery(
      VoiceCommandParser.parse('this month balance kitna hai'),
    );
    expect(balAns.primaryValue, '₹750');

    final personAns = svc.answerQuery(
      VoiceCommandParser.parse(
        'Ramesh ka hisab kitna hai',
        knownPersonNames: ['Ramesh'],
      ),
    );
    expect(personAns.primaryValue, '₹400');
    expect(personAns.ledgerTabHint, 'loan');

    Get.reset();
  });
}
