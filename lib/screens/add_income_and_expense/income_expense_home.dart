import 'package:spendly/controllers/expenseController.dart';
import 'package:spendly/controllers/incomeController.dart';
import 'package:spendly/screens/add_income_and_expense/add_expense.dart';
import 'package:spendly/screens/add_income_and_expense/add_income.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:spendly/widgets/app_guide_overlay.dart';
import '../../utils/colors.dart';

class IncomeExpenseHome extends StatefulWidget {
  const IncomeExpenseHome({super.key});

  @override
  State<IncomeExpenseHome> createState() => _IncomeExpenseHomeState();
}

class _IncomeExpenseHomeState extends State<IncomeExpenseHome>
    with SingleTickerProviderStateMixin {
  late TabController tabController;
  final incomeController = Get.find<IncomeController>();
  final expenseController = Get.find<ExpenseController>();
  final GlobalKey _tabSelectorKey = GlobalKey();
  final GlobalKey _balancePillKey = GlobalKey();

  @override
  void initState() {
    int initialIdx = 0;
    final args = Get.arguments;
    if (args is Map && args['initialIndex'] != null) {
      initialIdx = args['initialIndex'];
    } else if (args is int) {
      initialIdx = args;
    }
    tabController = TabController(initialIndex: initialIdx, length: 2, vsync: this);
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppGuideTour.showIfFirstTime(
        context: context,
        tourId: 'income_expense_home',
        steps: _buildGuideSteps(),
      );
    });
  }

  @override
  void dispose() {
    AppGuideTour.dismiss();
    tabController.dispose();
    super.dispose();
  }

  void _showGuide() {
    AppGuideTour.start(
      context: context,
      tourId: 'income_expense_home',
      steps: _buildGuideSteps(),
    );
  }

  List<GuideStep> _buildGuideSteps() {
    return [
      GuideStep(
        targetKey: _tabSelectorKey,
        title: 'Switch Income & Expense',
        description:
            'Tap Add Income to log money received, or Add Expense to record spending with category, date, and notes.',
        icon: Icons.swap_horiz_rounded,
        accentColor: AppColors.primary,
        borderRadius: 14,
      ),
      GuideStep(
        targetKey: _balancePillKey,
        title: 'Live Net Balance',
        description:
            'Shows your current overall balance so you can see the impact immediately after saving a transaction.',
        icon: Icons.account_balance_wallet_rounded,
        accentColor: AppColors.primary,
        borderRadius: 16,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: SafeArea(
          child: Column(
        children: [
          _buildHeader(),
          const SizedBox(height: 8),
          _buildTabSelector(),
          Expanded(
            child: TabBarView(
              controller: tabController,
              children: [
                AddIncome(),
                AddExpense(),
              ],
            ),
          )
        ],
      )),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: IconButton(
              onPressed: () => Get.back(),
              icon: const Icon(Icons.arrow_back_ios_new_rounded,
                  color: Color(0xFF1E293B), size: 16),
            ),
          ),
          const Expanded(
            child: Center(
              child: Text(
                "Add Transaction",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Color(0xFF1E293B),
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                onPressed: _showGuide,
                tooltip: 'Screen Guide',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 34, minHeight: 34),
                icon: const Icon(Icons.help_outline_rounded,
                    color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 4),
              Obx(() {
                final totalIncome = incomeController.incomeList.fold<double>(
                    0, (sum, item) => sum + (item['amount'] as double));
                final totalExpense = expenseController.expensesList
                    .fold<double>(
                        0, (sum, item) => sum + (item['amount'] as double));
                final balance = totalIncome - totalExpense;

                return Container(
                  key: _balancePillKey,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    "Bal: ₹${NumberFormat('#,###').format(balance)}",
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTabSelector() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        key: _tabSelectorKey,
        height: 48,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xFFE2E8F0).withOpacity(0.6),
          borderRadius: BorderRadius.circular(14),
        ),
        child: TabBar(
          controller: tabController,
          indicator: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          labelColor: AppColors.primary,
          unselectedLabelColor: Colors.grey.shade600,
          labelStyle:
              const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
          unselectedLabelStyle:
              const TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          dividerColor: Colors.transparent,
          indicatorSize: TabBarIndicatorSize.tab,
          tabs: [
            Tab(text: "add_income".tr),
            Tab(text: "add_expense".tr),
          ],
        ),
      ),
    );
  }
}
