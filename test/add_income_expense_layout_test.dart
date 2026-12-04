// ignore_for_file: must_call_super

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:spendly/controllers/expenseController.dart';
import 'package:spendly/controllers/incomeController.dart';
import 'package:spendly/res/components/custom_button.dart';
import 'package:spendly/screens/add_income_and_expense/add_expense.dart';
import 'package:spendly/screens/add_income_and_expense/add_income.dart';
import 'package:spendly/utils/app_translations.dart';

class _StubExpenseController extends ExpenseController {
  @override
  void onInit() {}

  @override
  Map<String, int> get categoryUsageCounts {
    expensesList.length;
    return const {};
  }

  @override
  Future<void> addExpense() async {}
}

class _StubIncomeController extends IncomeController {
  @override
  void onInit() {}

  @override
  Map<String, int> get categoryUsageCounts {
    incomeList.length;
    return const {};
  }

  @override
  Future<void> addIncome() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.testMode = true;
    Get.reset();
    Get.put<ExpenseController>(_StubExpenseController());
    Get.put<IncomeController>(_StubIncomeController());
  });

  tearDown(() {
    Get.reset();
  });

  testWidgets(
      'AddExpense Save button stays visible and separate from View All on compact phone',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        home: AddExpense(),
      ),
    );
    await tester.pumpAndSettle();

    final saveFinder = find.byType(CustomButton);
    final viewAllFinder = find.text('view_all'.tr);

    expect(saveFinder, findsOneWidget);
    expect(viewAllFinder, findsOneWidget);

    final saveRect = tester.getRect(saveFinder);
    final viewAllRect = tester.getRect(viewAllFinder);

    // Save button must be visible inside the viewport and positioned below the card header View All pill.
    expect(saveRect.bottom <= 640, isTrue);
    expect(saveRect.top > viewAllRect.bottom, isTrue);
    expect(saveRect.overlaps(viewAllRect), isFalse);
  });

  testWidgets(
      'AddIncome Save button stays visible and separate from View All on compact phone',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      GetMaterialApp(
        translations: AppTranslations(),
        locale: const Locale('en', 'US'),
        home: AddIncome(),
      ),
    );
    await tester.pumpAndSettle();

    final saveFinder = find.byType(CustomButton);
    final viewAllFinder = find.text('view_all'.tr);

    expect(saveFinder, findsOneWidget);
    expect(viewAllFinder, findsOneWidget);

    final saveRect = tester.getRect(saveFinder);
    final viewAllRect = tester.getRect(viewAllFinder);

    expect(saveRect.bottom <= 640, isTrue);
    expect(saveRect.top > viewAllRect.bottom, isTrue);
    expect(saveRect.overlaps(viewAllRect), isFalse);
  });
}
