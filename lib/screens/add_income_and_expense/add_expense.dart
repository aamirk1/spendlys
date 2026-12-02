import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spendly/controllers/expenseController.dart';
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
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 15,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      border: Border.all(color: Colors.grey.shade100),
                    ),
                    child: Form(
                      key: controller.formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Align(
                            alignment: Alignment.center,
                            child: Text(
                              "Enter Amount",
                              style: TextStyle(
                                  color: Colors.grey,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold),
                            ),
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
                                  fontSize: 34,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFE53935),
                                ),
                                decoration: InputDecoration(
                                  hintText: "₹ 0.00",
                                  hintStyle: TextStyle(
                                    color: const Color(0xFFE53935)
                                        .withOpacity(0.25),
                                    fontSize: 34,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.zero,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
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
                          const SizedBox(height: 16),
                          _buildPaymentModeSelector(context),
                          const SizedBox(height: 16),
                          Obx(() => EntryDateSelector(
                                label: 'Expense Date',
                                selectedDate: controller.selectedDate.value,
                                accentColor: Colors.redAccent,
                                lastDate: DateTime.now(),
                                onDateChanged: (d) =>
                                    controller.selectedDate.value = d,
                              )),
                          const SizedBox(height: 16),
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
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: PressableScale(
                              onTap: () async {
                                if (controller.formKey.currentState!
                                    .validate()) {
                                  await controller.addExpense();
                                }
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  color: Colors.redAccent,
                                  borderRadius: BorderRadius.circular(16),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.redAccent.withOpacity(0.2),
                                      blurRadius: 8,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  'save_expense'.tr,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0, top: 4.0),
                child: TextButton(
                  onPressed: () => Get.toNamed(RoutesName.viewAllExpenses),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'view_all'.tr,
                        style: const TextStyle(
                          color: Colors.redAccent,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 12,
                        color: Colors.redAccent,
                      ),
                    ],
                  ),
                ),
              ),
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
                final modeColor =
                    isSelected ? Colors.redAccent : Colors.grey.shade100;
                final textColor =
                    isSelected ? Colors.white : Colors.grey.shade700;

                IconData modeIcon = Icons.payment;
                if (mode == 'Cash')
                  modeIcon = Icons.money;
                else if (mode == 'Bank Transfer')
                  modeIcon = Icons.account_balance;
                else if (mode == 'Credit Card')
                  modeIcon = Icons.credit_card;
                else if (mode == 'UPI') modeIcon = Icons.qr_code;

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
                              : Colors.grey.shade200,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(modeIcon,
                              size: 14,
                              color: isSelected
                                  ? Colors.white
                                  : Colors.grey.shade600),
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
