import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spendly/controllers/expenseController.dart';
import 'package:spendly/controllers/incomeController.dart';
import 'package:spendly/controllers/loan_controller.dart';
import 'package:spendly/screens/business/invoice_list.dart';
import 'package:spendly/screens/business/customers_list.dart';

enum LedgerType { business, loan, expense }

class LedgerController extends GetxController {
  final selectedType = LedgerType.loan.obs;
  final isLoading = false.obs;

  // Search and Filter
  final searchQuery = ''.obs;
  final dateRange = Rxn<DateTimeRange>();
  final selectedQuickFilter =
      'all'.obs; // 'all', '1m', '3m', '6m', '1y', 'custom'
  final statusFilter =
      'all'.obs; // 'all', 'paid', 'unpaid', 'partial' (or 'income', 'expense')

  void applyQuickFilter(String filter) {
    selectedQuickFilter.value = filter;
    final now = DateTime.now();
    switch (filter) {
      case '1m':
        dateRange.value = DateTimeRange(
          start: DateTime(now.year, now.month - 1, now.day),
          end: now,
        );
        break;
      case '3m':
        dateRange.value = DateTimeRange(
          start: DateTime(now.year, now.month - 3, now.day),
          end: now,
        );
        break;
      case '6m':
        dateRange.value = DateTimeRange(
          start: DateTime(now.year, now.month - 6, now.day),
          end: now,
        );
        break;
      case '1y':
        dateRange.value = DateTimeRange(
          start: DateTime(now.year - 1, now.month, now.day),
          end: now,
        );
        break;
      case 'all':
      default:
        dateRange.value = null;
        break;
    }
  }

  // We reuse existing controllers for data
  final LoanController loanController = Get.find<LoanController>();
  final ExpenseController expenseController = Get.find<ExpenseController>();
  final IncomeController incomeController = Get.find<IncomeController>();

  // For business, we might need a separate controller or fetch logic
  final invoices = [].obs;
  final customers = <String, String>{}.obs; // ID -> Name map

  @override
  void onInit() {
    super.onInit();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Ensure Business controllers are registered for reactivity
      if (!Get.isRegistered<InvoiceListController>()) {
        Get.put(InvoiceListController());
      }

      // Listen to changes in source lists to update the resolved business list in real-time
      ever(Get.find<InvoiceListController>().invoices,
          (_) => _updateBusinessInvoices());
      ever(customers, (_) => _updateBusinessInvoices());

      // Default fetch for loans since it's initial selected type
      fetchData();
    });
  }

  void _updateBusinessInvoices() {
    if (!Get.isRegistered<InvoiceListController>()) return;
    final rawInvoices = Get.find<InvoiceListController>().invoices;
    invoices.value = rawInvoices.map((inv) {
      final name = getCustomerName(inv);
      return {...inv, 'resolved_customer_name': name};
    }).toList();
  }

  void setType(LedgerType type) {
    if (selectedType.value != type) {
      statusFilter.value = 'all';
    }
    selectedType.value = type;
    fetchData();
  }

  Future<void> fetchData({bool forceRefresh = false}) async {
    final bool hasLocalData = switch (selectedType.value) {
      LedgerType.business => invoices.isNotEmpty,
      LedgerType.loan => loanController.loans.isNotEmpty,
      LedgerType.expense => incomeController.incomeList.isNotEmpty ||
          expenseController.expensesList.isNotEmpty,
    };

    if (!hasLocalData || forceRefresh) {
      isLoading.value = true;
    }
    try {
      switch (selectedType.value) {
        case LedgerType.business:
          // 1. Fetch Customers first for mapping
          await _fetchCustomerMap();

          // 2. Reuse fetchInvoices
          if (Get.isRegistered<InvoiceListController>()) {
            await Get.find<InvoiceListController>()
                .fetchInvoices(refresh: forceRefresh);
          } else {
            Get.put(InvoiceListController());
            await Get.find<InvoiceListController>()
                .fetchInvoices(refresh: forceRefresh);
          }

          // 3. Inject names into local list
          _updateBusinessInvoices();
          break;
        case LedgerType.loan:
          await loanController.fetchLoans(forceRefresh: forceRefresh);
          break;
        case LedgerType.expense:
          await Future.wait([
            incomeController.fetchIncomes(forceRefresh: forceRefresh),
            expenseController.fetchExpenses(forceRefresh: forceRefresh),
          ]);
          break;
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _fetchCustomerMap() async {
    try {
      Get.put(CustomersController());
      await Get.find<CustomersController>().fetchCustomers();
      final List allCust = Get.find<CustomersController>().customers;
      final Map<String, String> mapping = {};
      for (var c in allCust) {
        if (c['id'] != null) {
          mapping[c['id'].toString()] = c['name']?.toString() ?? "Unknown";
        }
      }
      customers.value = mapping;
    } catch (_) {}
  }

  String getCustomerName(dynamic invoice) {
    if (invoice['customer'] != null && invoice['customer']['name'] != null) {
      return invoice['customer']['name'];
    }
    if (invoice['customer_name'] != null &&
        invoice['customer_name'].toString().isNotEmpty) {
      return invoice['customer_name'];
    }
    final String? custId = invoice['customer_id']?.toString();
    if (custId != null && customers.containsKey(custId)) {
      return customers[custId]!;
    }
    return "Unknown Customer";
  }

  /// Normalized status ('paid', 'partial', 'unpaid') for an invoice map.
  String normalizeBusinessStatus(dynamic inv) {
    final rawStatus = (inv['status'] ?? '').toString().toLowerCase().trim();
    final total = double.tryParse((inv['total'] ?? 0).toString()) ?? 0.0;
    final paid = double.tryParse((inv['paid_amount'] ?? 0).toString()) ?? 0.0;

    if (rawStatus == 'paid' || (total > 0 && paid >= total)) {
      return 'paid';
    }
    if (rawStatus.contains('partial') || (paid > 0 && paid < total)) {
      return 'partial';
    }
    return 'unpaid';
  }

  /// Normalized status ('paid', 'partial', 'unpaid') for a Loan object.
  String normalizeLoanStatus(dynamic loan) {
    final rawStatus = loan.status.value.toString().toLowerCase().trim();
    final double total = (loan.amount as num?)?.toDouble() ?? 0.0;
    final double paid = (loan.paidAmount.value as num?)?.toDouble() ?? 0.0;

    if (rawStatus == 'paid' || (total > 0 && paid >= total)) {
      return 'paid';
    }
    if (rawStatus.contains('partial') || paid > 0) {
      return 'partial';
    }
    return 'unpaid';
  }

  List get _baseBusiness => invoices.where((inv) {
        final q = searchQuery.value.trim().toLowerCase();
        final name =
            (inv['resolved_customer_name'] ?? '').toString().toLowerCase();
        final id = (inv['invoice_number'] ?? '').toString().toLowerCase();
        final status = (inv['status'] ?? '').toString().toLowerCase();
        final matchesSearch = q.isEmpty ||
            name.contains(q) ||
            id.contains(q) ||
            status.contains(q);

        bool matchesDate = true;
        if (dateRange.value != null && inv['date'] != null) {
          try {
            final d = DateTime.parse(inv['date'].toString());
            matchesDate = d.isAfter(dateRange.value!.start
                    .subtract(const Duration(seconds: 1))) &&
                d.isBefore(dateRange.value!.end.add(const Duration(days: 1)));
          } catch (_) {}
        }
        return matchesSearch && matchesDate;
      }).toList();

  // Filtered Getters
  List get filteredBusiness {
    final base = _baseBusiness;
    final sf = statusFilter.value;
    if (sf == 'all') return base;
    return base.where((inv) => normalizeBusinessStatus(inv) == sf).toList();
  }

  Map<String, int> get businessStatusCounts {
    final base = _baseBusiness;
    int paid = 0, unpaid = 0, partial = 0;
    for (final inv in base) {
      switch (normalizeBusinessStatus(inv)) {
        case 'paid':
          paid++;
          break;
        case 'partial':
          partial++;
          break;
        default:
          unpaid++;
      }
    }
    return {
      'all': base.length,
      'paid': paid,
      'unpaid': unpaid,
      'partial': partial
    };
  }

  List get _baseLoans {
    List all = [...loanController.borrowed, ...loanController.lent];
    all.sort((a, b) => b.date.compareTo(a.date));

    if (dateRange.value != null) {
      all = all.where((l) {
        return l.date.isAfter(
                dateRange.value!.start.subtract(const Duration(seconds: 1))) &&
            l.date.isBefore(dateRange.value!.end.add(const Duration(days: 1)));
      }).toList();
    }

    final q = searchQuery.value.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all
        .where((l) =>
            l.personName.toLowerCase().contains(q) ||
            (l.personPhone?.toLowerCase().contains(q) ?? false) ||
            (l.reason?.toLowerCase().contains(q) ?? false) ||
            (l.paymentMode?.toLowerCase().contains(q) ?? false))
        .toList();
  }

  List get filteredLoans {
    final base = _baseLoans;
    final sf = statusFilter.value;
    if (sf == 'all') return base;
    return base.where((l) => normalizeLoanStatus(l) == sf).toList();
  }

  Map<String, int> get loanStatusCounts {
    final base = _baseLoans;
    int paid = 0, unpaid = 0, partial = 0;
    for (final l in base) {
      switch (normalizeLoanStatus(l)) {
        case 'paid':
          paid++;
          break;
        case 'partial':
          partial++;
          break;
        default:
          unpaid++;
      }
    }
    return {
      'all': base.length,
      'paid': paid,
      'unpaid': unpaid,
      'partial': partial
    };
  }

  List get _baseExpenses {
    final incomes = incomeController.incomeList
        .map((e) => {...e, 'ledgerType': 'INCOME'})
        .toList();
    final expenses = expenseController.expensesList
        .map((e) => {...e, 'ledgerType': 'EXPENSE'})
        .toList();
    List all = [...incomes, ...expenses];
    all.sort(
        (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));

    if (dateRange.value != null) {
      all = all.where((item) {
        final d = item['date'] as DateTime;
        return d.isAfter(
                dateRange.value!.start.subtract(const Duration(seconds: 1))) &&
            d.isBefore(dateRange.value!.end.add(const Duration(days: 1)));
      }).toList();
    }

    final q = searchQuery.value.trim().toLowerCase();
    if (q.isEmpty) return all;
    return all.where((item) {
      final desc = (item['description'] ?? item['category'] ?? "Transaction")
          .toString()
          .toLowerCase();
      final cat = (item['category'] ?? '').toString().toLowerCase();
      final mode = (item['payment_mode'] ?? '').toString().toLowerCase();
      return desc.contains(q) || cat.contains(q) || mode.contains(q);
    }).toList();
  }

  List get filteredExpenses {
    final base = _baseExpenses;
    final sf = statusFilter.value;
    if (sf == 'income') {
      return base.where((item) => item['ledgerType'] == 'INCOME').toList();
    }
    if (sf == 'expense') {
      return base.where((item) => item['ledgerType'] == 'EXPENSE').toList();
    }
    return base;
  }

  Map<String, int> get expenseTypeCounts {
    final base = _baseExpenses;
    int inc = 0, exp = 0;
    for (final item in base) {
      if (item['ledgerType'] == 'INCOME') {
        inc++;
      } else {
        exp++;
      }
    }
    return {'all': base.length, 'income': inc, 'expense': exp};
  }
}
