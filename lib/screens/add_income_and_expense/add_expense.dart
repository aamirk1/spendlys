import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spendly/controllers/expenseController.dart';
import 'package:spendly/res/components/custom_button.dart';
import 'package:spendly/res/routes/routes_name.dart';
import 'package:spendly/screens/auth/components/my_text_field.dart';
import 'package:spendly/screens/home/widgets/pressable_scale.dart';
import 'package:spendly/widgets/dynamic_category_selector.dart';
import 'package:spendly/widgets/entry_date_selector.dart';

class AddExpense extends StatelessWidget {
  AddExpense({super.key});

  final controller = Get.find<ExpenseController>();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 15,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.grey.shade100,
                      ),
                    ),
                    child: Form(
                      key: controller.formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              const Center(
                                child: Text(
                                  "Enter Amount",
                                  style: TextStyle(
                                    color: Colors.grey,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              Align(
                                alignment: Alignment.centerRight,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(20),
                                  onTap: () => Get.toNamed(
                                      RoutesName.viewAllExpenses),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: Colors.redAccent
                                          .withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          'view_all'.tr,
                                          style: const TextStyle(
                                            color: Colors.redAccent,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 11,
                                          ),
                                        ),
                                        const SizedBox(width: 3),
                                        const Icon(
                                          Icons.arrow_forward_ios_rounded,
                                          size: 10,
                                          color: Colors.redAccent,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Align(
                            alignment: Alignment.center,
                            child: IntrinsicWidth(
                              child: TextField(
                                controller: controller.amountController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFE53935),
                                ),
                                decoration: InputDecoration(
                                  hintText: "₹ 0.00",
                                  hintStyle: TextStyle(
                                    color: const Color(0xFFE53935)
                                        .withValues(alpha: 0.25),
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            "Category",
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _buildCategorySelector(context),
                          const SizedBox(height: 12),
                          _buildPaymentModeSelector(context),
                          const SizedBox(height: 12),
                          Obx(() => EntryDateSelector(
                                label: 'Expense Date',
                                selectedDate: controller.selectedDate.value,
                                accentColor: Colors.redAccent,
                                lastDate: DateTime.now(),
                                onDateChanged: (d) =>
                                    controller.selectedDate.value = d,
                              )),
                          const SizedBox(height: 12),
                          Text(
                            "Description",
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Obx(() => MyTextField(
                                controller: controller.descriptionController,
                                hintText: 'description'.tr,
                                obscureText: false,
                                keyboardType: TextInputType.text,
                                prefixIcon: const Icon(
                                    Icons.description_outlined,
                                    color: Colors.redAccent),
                                errorMsg: controller.errorMsg.value,
                                validator: (val) {
                                  if (val == null || val.isEmpty) {
                                    return 'Please enter a description';
                                  }
                                  return null;
                                },
                              )),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Obx(() => CustomButton(
                    text: 'save_expense'.tr,
                    isLoading: controller.isLoading.value,
                    backgroundColor: Colors.redAccent,
                    borderRadius: 16,
                    height: 52,
                    onPressed: () async {
                      if (controller.formKey.currentState!.validate()) {
                        await controller.addExpense();
                      }
                    },
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategorySelector(BuildContext context) {
    return Obx(() => DynamicCategorySelector(
          sortedCategories: controller.sortedExpenseCategories,
          usageCounts: controller.categoryUsageCounts,
          selectedCategory: controller.selectedCategory.value,
          onSelected: (name) => controller.selectedCategory.value = name,
          accentColor: Colors.redAccent,
          pickerTitle: 'select_category'.tr,
        ));
  }

  Widget _buildPaymentModeSelector(BuildContext context) {
    final modes = controller.paymentModes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Payment Mode",
          style: TextStyle(
            color: Colors.grey.shade500,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 38,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: modes.length,
            itemBuilder: (context, index) {
              final mode = modes[index];
              return Obx(() {
                final isSelected = controller.selectedPaymentMode.value == mode;
                final isDark = Theme.of(context).brightness == Brightness.dark;
                final modeColor = isSelected
                    ? Colors.redAccent
                    : (isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.grey.shade100);
                final textColor = isSelected
                    ? Colors.white
                    : (isDark ? Colors.grey.shade300 : Colors.grey.shade700);

                final IconData modeIcon = switch (mode) {
                  'Cash' => Icons.money,
                  'Bank Transfer' => Icons.account_balance,
                  'Credit Card' => Icons.credit_card,
                  'UPI' => Icons.qr_code,
                  _ => Icons.payment,
                };

                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: PressableScale(
                    onTap: () {
                      controller.selectedPaymentMode.value = mode;
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: modeColor,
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
                          Icon(modeIcon,
                              size: 14,
                              color: isSelected
                                  ? Colors.white
                                  : (isDark
                                      ? Colors.grey.shade400
                                      : Colors.grey.shade600)),
                          const SizedBox(width: 6),
                          Text(
                            mode,
                            style: TextStyle(
                              color: textColor,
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
              });
            },
          ),
        ),
      ],
    );
  }
}
