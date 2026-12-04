import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:spendly/controllers/expenseController.dart';
import 'package:spendly/widgets/edit_transaction_sheet.dart';

class CategorywiseViewAllExpense extends StatelessWidget {
  CategorywiseViewAllExpense({super.key});

  final ExpenseController expenseController = Get.find<ExpenseController>();

  @override
  Widget build(BuildContext context) {
    // 🔹 Get selected category from arguments
    final String selectedCategory = Get.arguments;

    return Scaffold(
      appBar: AppBar(
        foregroundColor: Colors.white,
        backgroundColor: const Color(0xFFFF8D6C),
        title: Text("$selectedCategory Expenses"), // Show selected category
      ),
      body: SafeArea(child: Obx(() {
        // 🔹 Filter expenses by category
        final expenses = expenseController.expensesList
            .where((expense) => expense['category'] == selectedCategory)
            .toList();

        if (expenses.isEmpty) {
          return const Center(
              child: Text("No expenses found for this category."));
        }

        return ListView.builder(
          itemCount: expenses.length,
          itemBuilder: (context, index) {
            var expense = expenses[index];
            String category = expense['category'];
            String description = expense['description'];
            double amount = expense['amount'];
            DateTime date = expense['date'];
            var categoryData = expenseController.expenseCategories.firstWhere(
              (c) => c['name'] == category,
              orElse: () => {'icon': Icons.category, 'color': Colors.grey},
            );

            return Card(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: categoryData['color'],
                  child: Icon(categoryData['icon'], color: Colors.white),
                ),
                title: Text(
                  "₹${amount.toStringAsFixed(2)}",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(description),
                    Text(
                        "${DateFormat('dd/MM/yyyy hh:mm a').format(date)} • ${expense['payment_mode'] ?? 'Cash'}"),
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () => _editExpense(context, expense),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _confirmDelete(context, expense),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      })),
    );
  }

  // ✅ EDIT EXPENSE FUNCTION
  void _editExpense(BuildContext context, Map<String, dynamic> expense) {
    showEditTransactionSheet(
      context: context,
      transaction: expense,
      isExpense: true,
      sortedCategories: expenseController.sortedExpenseCategories,
      categoryUsageCounts: expenseController.categoryUsageCounts,
      paymentModes: expenseController.paymentModes,
      onSave: (id, updatedData) =>
          expenseController.updateExpense(id, updatedData),
    );
  }

  // ✅ DELETE CONFIRMATION FUNCTION
  void _confirmDelete(BuildContext context, Map<String, dynamic> expense) {
    Get.defaultDialog(
      title: "Delete Expense?",
      middleText: "Are you sure you want to delete this expense?",
      textConfirm: "Delete",
      textCancel: "Cancel",
      confirmTextColor: Colors.white,
      buttonColor: Colors.red,
      onConfirm: () {
        expenseController.deleteExpense(expense['id']);
        Get.back();
      },
    );
  }
}
