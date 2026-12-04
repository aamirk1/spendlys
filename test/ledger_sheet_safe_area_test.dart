// ignore_for_file: must_call_super

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:spendly/controllers/expenseController.dart';
import 'package:spendly/controllers/incomeController.dart';
import 'package:spendly/controllers/ledger_controller.dart';
import 'package:spendly/controllers/loan_controller.dart';
import 'package:spendly/models/loan_modal.dart';
import 'package:spendly/models/myuser.dart';
import 'package:spendly/screens/ledger/ledger_screen.dart';
import 'package:spendly/utils/app_translations.dart';

class _StubLoanController extends LoanController {
  @override
  void onInit() {}

  @override
  Future<void> fetchLoans({bool forceRefresh = false}) async {}
}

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

class _TestLedgerController extends LedgerController {
  @override
  void onInit() {}

  @override
  Future<void> fetchData({bool forceRefresh = false}) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _StubLoanController loanCtrl;

  setUp(() {
    Get.testMode = true;
    Get.reset();
    loanCtrl = Get.put<LoanController>(_StubLoanController()) as _StubLoanController;
    Get.put<ExpenseController>(_StubExpenseController());
    Get.put<IncomeController>(_StubIncomeController());
    Get.put<LedgerController>(_TestLedgerController());
  });

  tearDown(() {
    Get.reset();
  });

  testWidgets(
      'LedgerScreen Open Loan Details button stays above 48px system nav bar',
      (WidgetTester tester) async {
    const double screenHeight = 640;
    const double sysNavBar = 48;

    tester.view.physicalSize = const Size(360, screenHeight);
    tester.view.devicePixelRatio = 1.0;
    tester.view.padding = const FakeViewPadding(bottom: sysNavBar);
    tester.view.viewPadding = const FakeViewPadding(bottom: sysNavBar);
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
      tester.view.resetPadding();
      tester.view.resetViewPadding();
    });

    loanCtrl.loans.assignAll([
      Loan(
        id: 'loan-1',
        userId: 'u1',
        personName: 'Vishal',
        amount: 600,
        paidAmount: 100.0.obs,
        status: 'partially_paid'.obs,
        date: DateTime(2026, 12, 1),
        expectedReturnDate: DateTime(2026, 12, 20),
        type: 'lent',
        paymentMode: 'UPI',
        reason: 'Travel',
      ),
    ]);

    final user = MyUser(
      userId: 'u1',
      email: 'test@example.com',
      name: 'Test User',
      phoneNumber: '9999999999',
      lastLogin: Timestamp.now(),
    );

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        home: LedgerScreen(myUser: user),
      ),
    );
    await tester.pumpAndSettle();

    // Tap the loan entry card to open the detail preview bottom sheet.
    await tester.tap(find.text('Vishal'));
    await tester.pumpAndSettle();

    final buttonFinder = find.widgetWithText(ElevatedButton, 'Open Loan Details');
    expect(buttonFinder, findsOneWidget);

    final rect = tester.getRect(buttonFinder);
    // Button must clear the 48px bottom system navigation bar completely.
    expect(rect.bottom <= screenHeight - sysNavBar, isTrue);
  });
}
