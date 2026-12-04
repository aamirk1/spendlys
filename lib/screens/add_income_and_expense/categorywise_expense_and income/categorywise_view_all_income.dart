import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:spendly/controllers/incomeController.dart';
import 'package:spendly/widgets/edit_transaction_sheet.dart';

class ViewAllIncome extends StatelessWidget {
  ViewAllIncome({super.key});

  final IncomeController incomeController = Get.find<IncomeController>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          foregroundColor: Colors.white,
          backgroundColor: Color(0xFFE064F7),
          automaticallyImplyLeading: false,
          title: Center(child: const Text("All Incomes"))),
      body: SafeArea(child: Obx(() {
        final incomes = incomeController.incomeList;

        if (incomes.isEmpty) {
          return const Center(child: Text("No incomes found."));
        }

        return ListView.builder(
          itemCount: incomes.length,
          itemBuilder: (context, index) {
            var income = incomes[index];

            String category = income['category'];
            String description = income['description'];
            double amount = income['amount'];
            DateTime date = income['date'];

            // Get category icon & color
            var categoryData = incomeController.incomeCategories.firstWhere(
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
                title: Text("₹${amount.toStringAsFixed(2)}",
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(description),
                    Text(DateFormat('dd/MM/yyyy hh:mm a')
                        .format(date)), // ✅ Date & Time
                  ],
                ),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.edit, color: Colors.blue),
                      onPressed: () => _editIncome(context, income),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () => _confirmDelete(context, income),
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

  // ✅ EDIT INCOME FUNCTION
  void _editIncome(BuildContext context, Map<String, dynamic> income) {
    showEditTransactionSheet(
      context: context,
      transaction: income,
      isExpense: false,
      sortedCategories: incomeController.sortedIncomeCategories,
      categoryUsageCounts: incomeController.categoryUsageCounts,
      paymentModes: incomeController.paymentModes,
      onSave: (id, updatedData) =>
          incomeController.updateIncome(id, updatedData),
    );
  }

  // ✅ DELETE CONFIRMATION FUNCTION
  void _confirmDelete(BuildContext context, Map<String, dynamic> income) {
    Get.defaultDialog(
      title: "Delete Income?",
      middleText: "Are you sure you want to delete this income?",
      textConfirm: "Delete",
      textCancel: "Cancel",
      confirmTextColor: Colors.white,
      buttonColor: Colors.red,
      onConfirm: () {
        incomeController.deleteIncome(income['id']);
        Get.back();
      },
    );
  }
}
