import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:spendly/res/components/custom_button.dart';
import 'package:spendly/screens/home/widgets/pressable_scale.dart';
import 'package:spendly/utils/colors.dart';
import 'package:spendly/utils/utils.dart';
import 'package:spendly/widgets/dynamic_category_selector.dart';
import 'package:spendly/widgets/entry_date_selector.dart';

/// Shows a bottom sheet to edit all fields of an income or expense transaction:
/// amount, category, payment mode/type, date & time, and description.
Future<void> showEditTransactionSheet({
  required BuildContext context,
  required Map<String, dynamic> transaction,
  required bool isExpense,
  required List<Map<String, dynamic>> sortedCategories,
  required Map<String, int> categoryUsageCounts,
  required List<String> paymentModes,
  required Future<void> Function(String id, Map<String, dynamic> updatedData)
      onSave,
}) async {
  final Color accentColor = isExpense ? Colors.redAccent : AppColors.primary;
  final String title = isExpense ? 'Edit Expense' : 'Edit Income';

  final double initialAmount = (transaction['amount'] as num?)?.toDouble() ?? 0;
  final TextEditingController amountController = TextEditingController(
    text: initialAmount == initialAmount.roundToDouble()
        ? initialAmount.toStringAsFixed(0)
        : initialAmount.toString(),
  );
  final TextEditingController descriptionController = TextEditingController(
    text: transaction['description']?.toString() ?? '',
  );

  final String initialCategory = transaction['category']?.toString() ?? '';
  String selectedCategory = initialCategory;
  if (selectedCategory.isEmpty && sortedCategories.isNotEmpty) {
    selectedCategory = sortedCategories.first['name']?.toString() ?? '';
  }

  final List<String> effectiveModes = List<String>.from(paymentModes);
  String initialMode = transaction['payment_mode']?.toString() ?? 'Cash';
  if (initialMode.isEmpty) initialMode = 'Cash';
  if (!effectiveModes.contains(initialMode)) {
    effectiveModes.add(initialMode);
  }
  String selectedPaymentMode = initialMode;

  final dynamic rawDate = transaction['date'];
  DateTime selectedDate;
  if (rawDate is DateTime) {
    selectedDate = rawDate;
  } else if (rawDate is String) {
    selectedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
  } else {
    selectedDate = DateTime.now();
  }

  final formKey = GlobalKey<FormState>();

  await Get.bottomSheet(
    StatefulBuilder(
      builder: (sheetContext, setState) {
        final theme = Theme.of(sheetContext);
        final isDark = theme.brightness == Brightness.dark;

        return Container(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.of(sheetContext).viewInsets.bottom + 24,
          ),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Get.back(),
                        icon: const Icon(Icons.close_rounded, size: 20),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Amount',
                      prefixIcon:
                          Icon(Icons.currency_rupee, color: accentColor),
                      filled: true,
                      fillColor: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : const Color(0xFFF8F9FD),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.grey.shade200),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.1)
                              : Colors.grey.shade200,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: accentColor, width: 1.5),
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Please enter an amount';
                      }
                      final parsed = double.tryParse(val.trim());
                      if (parsed == null || parsed <= 0) {
                        return 'Enter a valid amount greater than 0';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Category',
                    style: TextStyle(
                      color: isDark ? Colors.white60 : Colors.grey.shade500,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DynamicCategorySelector(
                    sortedCategories: sortedCategories,
                    usageCounts: categoryUsageCounts,
                    selectedCategory: selectedCategory,
                    onSelected: (name) =>
                        setState(() => selectedCategory = name),
                    accentColor: accentColor,
                    pickerTitle: 'select_category'.tr,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Payment Type',
                    style: TextStyle(
                      color: isDark ? Colors.white60 : Colors.grey.shade500,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 38,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: effectiveModes.length,
                      itemBuilder: (context, index) {
                        final mode = effectiveModes[index];
                        final isSelected = selectedPaymentMode == mode;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: PressableScale(
                            onTap: () =>
                                setState(() => selectedPaymentMode = mode),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? accentColor
                                    : (isDark
                                        ? Colors.white.withValues(alpha: 0.06)
                                        : Colors.grey.shade100),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: isSelected
                                      ? Colors.transparent
                                      : (isDark
                                          ? Colors.white.withValues(alpha: 0.12)
                                          : Colors.grey.shade200),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    _paymentModeIcon(mode),
                                    size: 14,
                                    color: isSelected
                                        ? Colors.white
                                        : (isDark
                                            ? Colors.white70
                                            : Colors.grey.shade600),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    mode,
                                    style: TextStyle(
                                      color: isSelected
                                          ? Colors.white
                                          : (isDark
                                              ? Colors.white
                                              : Colors.grey.shade700),
                                      fontSize: 12,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  EntryDateSelector(
                    label: isExpense ? 'Expense Date' : 'Income Date',
                    selectedDate: selectedDate,
                    accentColor: accentColor,
                    lastDate: DateTime.now(),
                    onDateChanged: (d) => setState(() => selectedDate = d),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () async {
                      final pickedTime = await showTimePicker(
                        context: sheetContext,
                        initialTime: TimeOfDay.fromDateTime(selectedDate),
                      );
                      if (pickedTime != null) {
                        setState(() {
                          selectedDate = DateTime(
                            selectedDate.year,
                            selectedDate.month,
                            selectedDate.day,
                            pickedTime.hour,
                            pickedTime.minute,
                          );
                        });
                      }
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.05)
                            : const Color(0xFFF8F9FD),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.1)
                              : Colors.grey.shade200,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.access_time_rounded,
                              size: 16, color: accentColor),
                          const SizedBox(width: 8),
                          Text(
                            'Time: ${DateFormat('hh:mm a').format(selectedDate)}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'Change',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: accentColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: descriptionController,
                    maxLines: 2,
                    minLines: 1,
                    decoration: InputDecoration(
                      labelText: 'Description',
                      prefixIcon:
                          Icon(Icons.description_outlined, color: accentColor),
                      filled: true,
                      fillColor: isDark
                          ? Colors.white.withValues(alpha: 0.05)
                          : const Color(0xFFF8F9FD),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: Colors.grey.shade200),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.1)
                              : Colors.grey.shade200,
                        ),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide(color: accentColor, width: 1.5),
                      ),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Please enter a description';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 24),
                  CustomButton(
                    text: 'Save Changes',
                    backgroundColor: accentColor,
                    borderRadius: 16,
                    height: 52,
                    onPressed: () async {
                      if (!formKey.currentState!.validate()) return;
                      if (selectedCategory.isEmpty) {
                        Utils.showSnackbar(
                            'Error', 'Please select a category.');
                        return;
                      }
                      await onSave(
                        transaction['id'].toString(),
                        {
                          'amount': double.parse(amountController.text.trim()),
                          'description': descriptionController.text.trim(),
                          'category': selectedCategory,
                          'payment_mode': selectedPaymentMode,
                          'type': isExpense ? 'expense' : 'income',
                          'date': selectedDate.toIso8601String(),
                        },
                      );
                      if (Get.isBottomSheetOpen ?? false) {
                        Get.back();
                      }
                    },
                  ),
                ],
              ),
              ),
            ),
          ),
        );
      },
    ),
    isScrollControlled: true,
  );

  amountController.dispose();
  descriptionController.dispose();
}

IconData _paymentModeIcon(String mode) {
  switch (mode) {
    case 'Cash':
      return Icons.money_rounded;
    case 'Bank Transfer':
      return Icons.account_balance_rounded;
    case 'Credit Card':
      return Icons.credit_card_rounded;
    case 'UPI':
      return Icons.qr_code_rounded;
    default:
      return Icons.payment_rounded;
  }
}
