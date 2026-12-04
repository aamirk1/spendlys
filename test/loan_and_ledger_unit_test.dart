// ignore_for_file: must_call_super

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:spendly/controllers/expenseController.dart';
import 'package:spendly/controllers/incomeController.dart';
import 'package:spendly/controllers/ledger_controller.dart';
import 'package:spendly/controllers/loan_controller.dart';
import 'package:spendly/models/loan_modal.dart';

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
  late _StubExpenseController expenseCtrl;
  late _StubIncomeController incomeCtrl;
  late _TestLedgerController ledgerCtrl;

  setUp(() {
    Get.testMode = true;
    Get.reset();
    loanCtrl = Get.put<LoanController>(_StubLoanController()) as _StubLoanController;
    expenseCtrl =
        Get.put<ExpenseController>(_StubExpenseController()) as _StubExpenseController;
    incomeCtrl =
        Get.put<IncomeController>(_StubIncomeController()) as _StubIncomeController;
    ledgerCtrl = _TestLedgerController();
  });

  tearDown(() {
    Get.reset();
  });

  group('Loan model & LoanController helpers', () {
    test('Loan.fromMap parses addition entries and snake/camel fields cleanly',
        () {
      final loan = Loan.fromMap({
        'user_id': 'u-1',
        'person_name': 'Vishal',
        'person_phone': '9876543210',
        'amount': 600.0,
        'paid_amount': 150.0,
        'status': 'partially_paid',
        'date': '2026-12-01T10:00:00.000Z',
        'expected_return_date': '2026-12-15T10:00:00.000Z',
        'type': 'lent',
        'payment_mode': 'UPI',
        'reason': 'Travel advance',
        'payment_history': [
          {
            'entry_type': 'initial',
            'amount': 100,
            'timestamp': '2026-12-01T10:00:00.000Z',
            'payment_mode': 'Cash',
          },
          {
            'entry_type': 'addition',
            'amount': 500,
            'timestamp': '2026-12-05T11:30:00.000Z',
            'note': 'Added more',
            'payment_mode': 'UPI',
          },
        ],
      }, 'loan-1');

      expect(loan.id, 'loan-1');
      expect(loan.personName, 'Vishal');
      expect(loan.amount, 600.0);
      expect(loan.paidAmount.value, 150.0);
      expect(loan.status.value, 'partially_paid');
      expect(loan.paymentHistory.length, 2);
      expect(loan.paymentHistory[0]['entry_type'], 'initial');
      expect(loan.paymentHistory[1]['entry_type'], 'addition');
      expect(loan.paymentHistory[1]['note'], 'Added more');

      final serialized = loan.serializedPaymentHistory();
      expect(serialized[1]['timestamp'], isA<String>());
      expect(serialized[1]['payment_mode'], 'UPI');
    });

    test('getOpenLoansForType excludes paid loans and totals reflect remaining',
        () {
      final openLent = Loan(
        id: 'l1',
        userId: 'u1',
        personName: 'Vishal',
        amount: 600,
        paidAmount: 100.0.obs,
        status: 'partially_paid'.obs,
        date: DateTime(2026, 12, 1),
        type: 'lent',
      );
      final paidLent = Loan(
        id: 'l2',
        userId: 'u1',
        personName: 'Rohan',
        amount: 400,
        paidAmount: 400.0.obs,
        status: 'paid'.obs,
        date: DateTime(2026, 12, 2),
        type: 'lent',
      );
      final openBorrowed = Loan(
        id: 'b1',
        userId: 'u1',
        personName: 'Amit',
        amount: 1000,
        paidAmount: 250.0.obs,
        status: 'pending'.obs,
        date: DateTime(2026, 12, 3),
        type: 'borrowed',
      );

      loanCtrl.loans.assignAll([openLent, paidLent, openBorrowed]);

      final openLentList = loanCtrl.getOpenLoansForType('lent');
      expect(openLentList.length, 1);
      expect(openLentList.first.id, 'l1');

      expect(loanCtrl.totalLent, 500.0);
      expect(loanCtrl.totalBorrowed, 750.0);
    });
  });

  group('LedgerController normalization, filtering & counts', () {
    test('normalizeBusinessStatus classifies paid, partial, and unpaid accurately',
        () {
      expect(
        ledgerCtrl.normalizeBusinessStatus(
            {'status': 'paid', 'total': 500, 'paid_amount': 500}),
        'paid',
      );
      expect(
        ledgerCtrl.normalizeBusinessStatus(
            {'status': 'pending', 'total': 500, 'paid_amount': 500}),
        'paid',
      );
      expect(
        ledgerCtrl.normalizeBusinessStatus(
            {'status': 'pending', 'total': 500, 'paid_amount': 200}),
        'partial',
      );
      expect(
        ledgerCtrl.normalizeBusinessStatus(
            {'status': 'partially_paid', 'total': 500, 'paid_amount': 0}),
        'partial',
      );
      expect(
        ledgerCtrl.normalizeBusinessStatus(
            {'status': 'pending', 'total': 500, 'paid_amount': 0}),
        'unpaid',
      );
    });

    test('loanStatusCounts and filteredLoans distinguish paid, partial, unpaid',
        () {
      loanCtrl.loans.assignAll([
        Loan(
          id: '1',
          userId: 'u1',
          personName: 'Vishal',
          amount: 500,
          paidAmount: 0.0.obs,
          status: 'pending'.obs,
          date: DateTime(2026, 12, 1),
          type: 'lent',
          paymentMode: 'Cash',
        ),
        Loan(
          id: '2',
          userId: 'u1',
          personName: 'Kiran',
          amount: 1000,
          paidAmount: 400.0.obs,
          status: 'partially_paid'.obs,
          date: DateTime(2026, 12, 2),
          type: 'borrowed',
          paymentMode: 'UPI',
        ),
        Loan(
          id: '3',
          userId: 'u1',
          personName: 'Meera',
          amount: 300,
          paidAmount: 300.0.obs,
          status: 'paid'.obs,
          date: DateTime(2026, 12, 3),
          type: 'lent',
        ),
      ]);

      expect(ledgerCtrl.loanStatusCounts, {
        'all': 3,
        'paid': 1,
        'unpaid': 1,
        'partial': 1,
      });

      ledgerCtrl.statusFilter.value = 'unpaid';
      expect(ledgerCtrl.filteredLoans.map((e) => e.id).toList(), ['1']);

      ledgerCtrl.statusFilter.value = 'partial';
      expect(ledgerCtrl.filteredLoans.map((e) => e.id).toList(), ['2']);

      ledgerCtrl.statusFilter.value = 'paid';
      expect(ledgerCtrl.filteredLoans.map((e) => e.id).toList(), ['3']);

      ledgerCtrl.statusFilter.value = 'all';
      ledgerCtrl.searchQuery.value = 'upi';
      expect(ledgerCtrl.filteredLoans.map((e) => e.id).toList(), ['2']);
    });

    test('filteredBusiness & businessStatusCounts filter invoices by status and query',
        () {
      ledgerCtrl.invoices.assignAll([
        {
          'invoice_number': 'INV-001',
          'resolved_customer_name': 'Alpha Traders',
          'status': 'paid',
          'total': 1200,
          'paid_amount': 1200,
          'date': '2026-12-01',
        },
        {
          'invoice_number': 'INV-002',
          'resolved_customer_name': 'Beta Corp',
          'status': 'pending',
          'total': 1000,
          'paid_amount': 0,
          'date': '2026-12-02',
        },
      ]);

      expect(ledgerCtrl.businessStatusCounts, {
        'all': 2,
        'paid': 1,
        'unpaid': 1,
        'partial': 0,
      });

      ledgerCtrl.statusFilter.value = 'paid';
      expect(ledgerCtrl.filteredBusiness.length, 1);
      expect(ledgerCtrl.filteredBusiness.first['invoice_number'], 'INV-001');

      ledgerCtrl.statusFilter.value = 'all';
      ledgerCtrl.searchQuery.value = 'beta';
      expect(ledgerCtrl.filteredBusiness.length, 1);
      expect(ledgerCtrl.filteredBusiness.first['invoice_number'], 'INV-002');
    });

    test('filteredExpenses, expenseTypeCounts, applyQuickFilter, and setType work',
        () {
      final now = DateTime.now();
      incomeCtrl.incomeList.assignAll([
        {
          'id': 'i1',
          'amount': 5000,
          'category': 'Salary',
          'description': 'Monthly pay',
          'payment_mode': 'Bank Transfer',
          'date': now,
        },
      ]);
      expenseCtrl.expensesList.assignAll([
        {
          'id': 'e1',
          'amount': 250,
          'category': 'Food',
          'description': 'Lunch',
          'payment_mode': 'UPI',
          'date': now.subtract(const Duration(days: 5)),
        },
        {
          'id': 'e2',
          'amount': 900,
          'category': 'Travel',
          'description': 'Old trip',
          'payment_mode': 'Cash',
          'date': now.subtract(const Duration(days: 200)),
        },
      ]);

      expect(ledgerCtrl.expenseTypeCounts, {
        'all': 3,
        'income': 1,
        'expense': 2,
      });

      ledgerCtrl.statusFilter.value = 'expense';
      expect(ledgerCtrl.filteredExpenses.length, 2);

      ledgerCtrl.applyQuickFilter('1m');
      expect(ledgerCtrl.dateRange.value, isA<DateTimeRange>());
      expect(ledgerCtrl.filteredExpenses.length, 1);
      expect(ledgerCtrl.filteredExpenses.first['id'], 'e1');

      ledgerCtrl.setType(LedgerType.business);
      expect(ledgerCtrl.selectedType.value, LedgerType.business);
      expect(ledgerCtrl.statusFilter.value, 'all');
    });
  });
}
