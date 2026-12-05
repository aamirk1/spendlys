// // ignore_for_file: file_names

import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:spendly/core/services/local_cache_service.dart';
import 'package:spendly/services/auth_service.dart';
import 'package:spendly/core/services/api_service.dart';
import 'package:spendly/core/services/reminder_notification_service.dart';
import 'package:get/get.dart';
import 'package:spendly/utils/category_usage_helper.dart';
import 'package:spendly/utils/utils.dart';

class IncomeController extends GetxController {
  final amountController = TextEditingController();
  final descriptionController = TextEditingController();
  var selectedCategory = ''.obs;
  var selectedPaymentMode = 'Cash'.obs;
  final Rx<DateTime> selectedDate = DateTime.now().obs;
  final List<String> paymentModes = [
    'Cash',
    'Bank Transfer',
    'Credit Card',
    'UPI',
    'Other'
  ];
  final formKey = GlobalKey<FormState>();

  final RxList<Map<String, dynamic>> incomeCategories = <Map<String, dynamic>>[
    {
      'name': 'Salary',
      'icon': CupertinoIcons.money_dollar_circle_fill,
      'color': Color(0xFF4CAF50),
    },
    {
      'name': 'Business',
      'icon': CupertinoIcons.briefcase_fill,
      'color': Color(0xFF2196F3),
    },
    {
      'name': 'Gift',
      'icon': CupertinoIcons.gift_fill,
      'color': Color(0xFFE91E63),
    },
    {
      'name': 'Loan',
      'icon': CupertinoIcons.creditcard_fill,
      'color': Color(0xFFFF9800),
    },
    {
      'name': 'Sales',
      'icon': CupertinoIcons.cart_fill,
      'color': Color(0xFF00BCD4),
    },
    {
      'name': 'Investment',
      'icon': CupertinoIcons.chart_bar_alt_fill,
      'color': Color(0xFF673AB7),
    },
    {
      'name': 'Rental Income',
      'icon': CupertinoIcons.house_fill,
      'color': Color(0xFF3F51B5),
    },
    {
      'name': 'Freelance',
      'icon': CupertinoIcons.device_laptop,
      'color': Color(0xFF009688),
    },
    {
      'name': 'Bonus',
      'icon': CupertinoIcons.star_circle_fill,
      'color': Color(0xFFFFC107),
    },
    {
      'name': 'Royalty',
      'icon': CupertinoIcons.music_note_2,
      'color': Color(0xFF9C27B0),
    },
    {
      'name': 'Dividend',
      'icon': CupertinoIcons.arrowtriangle_up_circle_fill,
      'color': Color(0xFF4DB6AC),
    },
    {
      'name': 'Refund',
      'icon': CupertinoIcons.arrow_2_squarepath,
      'color': Color(0xFF607D8B),
    },
    // {
    //   'name': 'Scholarship',
    //   'icon': CupertinoIcons.book_fill,
    //   'color': Color(0xFFCDDC39),
    // },
    {
      'name': 'Other',
      'icon': CupertinoIcons.question_circle_fill,
      'color': Color(0xFF9E9E9E),
    },
  ].obs;

  var errorMsg = Rx<String?>(null);
  var isLoading = false.obs;
  var categoryTotals = <String, double>{}.obs;
  var incomeList = <Map<String, dynamic>>[].obs;
  var totalIncome = 0.0.obs;
  var chartData = <Map<String, dynamic>>[].obs;
  var filteredIncomes = <Map<String, dynamic>>[].obs;
  final RxInt _usageVersion = 0.obs;

  Map<String, int> get categoryUsageCounts {
    incomeList.length;
    _usageVersion.value;
    final userId = Get.isRegistered<AuthService>()
        ? Get.find<AuthService>().currentUserId
        : null;
    return CategoryUsageHelper.getUsageCounts(
      baseStorageKey: 'income_category_usage',
      userId: userId,
      transactions: incomeList,
    );
  }

  List<Map<String, dynamic>> get sortedIncomeCategories =>
      CategoryUsageHelper.sortByUsage(
        categories: incomeCategories,
        counts: categoryUsageCounts,
      );

  @override
  void onInit() {
    super.onInit();
    fetchIncomes();
  }

  Future<void> fetchIncomes({bool forceRefresh = false}) async {
    String? userId = Get.find<AuthService>().currentUserId;
    if (userId == null) return;

    final cacheKey = 'GET_/transactions/?user_id=$userId&type=income';
    final cachedData = LocalCacheService.getCache(cacheKey);
    if (!forceRefresh && cachedData != null && cachedData is List) {
      _parseAndSetIncomes(cachedData);
      return;
    }

    if (cachedData != null && cachedData is List) {
      _parseAndSetIncomes(cachedData);
    } else {
      isLoading(true);
    }

    try {
      final response =
          await ApiService.get('/transactions/?user_id=$userId&type=income');
      if (response.statusCode == 200 || response.statusCode == 202) {
        if (response.statusCode == 200) {
          List<dynamic> data = jsonDecode(response.body);
          _parseAndSetIncomes(data);
        }
      } else {
        Utils.showSnackbar(
            'Error', 'Failed to fetch incomes: ${response.body}');
      }
    } catch (e) {
      Utils.showSnackbar('Error', 'An error occurred: $e');
    } finally {
      isLoading(false);
    }
  }

  void _parseAndSetIncomes(List<dynamic> data) {
    List<Map<String, dynamic>> tempIncomes = [];
    Map<String, double> tempTotals = {};
    double total = 0;

    for (var item in data) {
      String category = item['category'] ?? 'Unknown';
      double amount = (item['amount'] as num).toDouble();
      DateTime date = DateTime.parse(item['date']);

      tempTotals[category] = (tempTotals[category] ?? 0) + amount;
      total += amount;

      tempIncomes.add({
        'id': item['id'].toString(),
        'description': item['description'] ?? '',
        'category': category,
        'amount': amount,
        'date': date,
        'status': item['status'] ?? 'synced',
        'payment_mode': item['payment_mode'] ?? 'Cash',
      });
    }

    incomeList.value = tempIncomes;
    categoryTotals.value = tempTotals;
    totalIncome.value = total;
    updateChartData();

    try {
      if (Get.isRegistered<ReminderNotificationService>()) {
        Get.find<ReminderNotificationService>().checkAndRescheduleDailyReminder();
      }
    } catch (e) {
      print("Error calling checkAndRescheduleDailyReminder in IncomeController: $e");
    }
  }

  // Inside your IncomeController
  Future<void> fetchChartIncomeTotals(String filter) async {
    String? userId = Get.find<AuthService>().currentUserId;
    if (userId == null) return;

    await fetchIncomes(forceRefresh: true);
  }

  void updateChartData() {
    final Map<String, double> dataMap = {};
    for (var income in incomeList) {
      final dateKey = income['date'].toIso8601String().substring(0, 10);
      dataMap[dateKey] = (dataMap[dateKey] ?? 0) + income['amount'];
    }
    chartData.value =
        dataMap.entries.map((e) => {'date': e.key, 'amount': e.value}).toList();
  }

  Future<void> addIncome() async {
    final amountStr = amountController.text.trim();
    if (amountStr.isEmpty) {
      Utils.showSnackbar('Error', 'Please enter an amount.');
      return;
    }

    final amount = double.tryParse(amountStr);
    if (amount == null) {
      Utils.showSnackbar('Error', 'Please enter a valid amount.');
      return;
    }

    if (selectedCategory.value.isEmpty) {
      Utils.showSnackbar('Error', 'Please select a category.');
      return;
    }

    final saved = await saveIncomeEntry(
      amount: amount,
      category: selectedCategory.value,
      description: descriptionController.text.trim(),
      paymentMode: selectedPaymentMode.value,
      date: selectedDate.value,
    );

    if (saved) {
      amountController.clear();
      descriptionController.clear();
      selectedCategory.value = '';
      selectedDate.value = DateTime.now();
    }
  }

  /// Programmatic income creation shared by form UI and voice assistant.
  Future<bool> saveIncomeEntry({
    required double amount,
    required String category,
    String description = '',
    String paymentMode = 'Cash',
    DateTime? date,
  }) async {
    final userId = Get.find<AuthService>().currentUserId;
    if (userId == null) {
      Utils.showSnackbar('Error', 'User not logged in.');
      return false;
    }

    if (amount <= 0) {
      Utils.showSnackbar('Error', 'Please enter a valid amount.');
      return false;
    }

    final effectiveCategory = category.trim().isEmpty ? 'Other' : category.trim();
    final effectiveDate = date ?? DateTime.now();

    isLoading(true);
    try {
      final response = await ApiService.post('/transactions/', body: {
        'user_id': userId,
        'amount': amount,
        'description': description.trim(),
        'category': effectiveCategory,
        'type': 'income',
        'payment_mode': paymentMode,
        'date': effectiveDate.toIso8601String(),
      });

      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 202) {
        CategoryUsageHelper.recordUsage(
          baseStorageKey: 'income_category_usage',
          userId: userId,
          category: effectiveCategory,
          transactions: incomeList,
        );
        _usageVersion.value++;
        final isOffline = response.statusCode == 202;
        Utils.showSnackbar(
            isOffline ? 'Offline' : 'Success',
            isOffline
                ? 'Income added offline. Will sync when online.'
                : 'Income added successfully!',
            isError: false);
        fetchIncomes(forceRefresh: true); // Refresh list
        return true;
      } else {
        Utils.showSnackbar('Error', 'Failed to add income: ${response.body}');
        return false;
      }
    } catch (e) {
      Utils.showSnackbar('Error', 'Failed to add income: $e');
      return false;
    } finally {
      isLoading(false);
    }
  }

  Future<void> updateIncome(
      String docId, Map<String, dynamic> updatedData) async {
    isLoading(true);
    try {
      final response =
          await ApiService.put('/transactions/$docId', body: updatedData);
      if (response.statusCode == 200 || response.statusCode == 202) {
        final isOffline = response.statusCode == 202;
        Utils.showSnackbar(
            isOffline ? 'Offline' : 'Success',
            isOffline
                ? 'Income update saved offline. Will sync when online.'
                : 'Income updated successfully',
            isError: false);
        fetchIncomes(forceRefresh: true); // Refresh list
      } else {
        Utils.showSnackbar(
            'Error', 'Failed to update income: ${response.body}');
      }
    } catch (e) {
      Utils.showSnackbar('Error', 'Failed to update income: $e');
    } finally {
      isLoading(false);
    }
  }

  Future<void> deleteIncome(String docId) async {
    isLoading(true);
    try {
      final response = await ApiService.delete('/transactions/$docId');
      if (response.statusCode == 200 || response.statusCode == 202) {
        final isOffline = response.statusCode == 202;
        Utils.showSnackbar(
            isOffline ? 'Offline' : 'Deleted',
            isOffline
                ? 'Income deletion scheduled offline. Will sync when online.'
                : 'Income removed successfully',
            isError: false);
        // Immediate local removal for cross-screen reactivity
        incomeList.removeWhere((e) => e['id'].toString() == docId);
        fetchIncomes(forceRefresh: true); // Refresh list
      } else {
        Utils.showSnackbar(
            'Error', 'Failed to delete income: ${response.body}');
      }
    } catch (e) {
      Utils.showSnackbar('Error', 'Failed to delete income: $e');
    } finally {
      isLoading(false);
    }
  }
}
