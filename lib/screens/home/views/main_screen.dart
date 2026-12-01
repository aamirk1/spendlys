import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:get/get.dart';
import 'package:spendly/controllers/expenseController.dart';
import 'package:spendly/controllers/incomeController.dart';
import 'package:spendly/controllers/loan_controller.dart';
import 'package:spendly/controllers/payment_controller.dart';
import 'package:spendly/models/myuser.dart';
import 'package:spendly/res/routes/routes_name.dart';
import 'package:spendly/screens/business/business_home_view.dart';
import 'package:spendly/screens/home/widgets/balance_card.dart';
import 'package:spendly/screens/home/widgets/home_app_bar.dart';
import 'package:spendly/screens/home/widgets/home_shortcuts_grid.dart';
import 'package:spendly/screens/home/widgets/overview_cards_list.dart';
import 'package:spendly/screens/home/widgets/premium_insights_banner.dart';
import 'package:spendly/screens/home/widgets/pressable_scale.dart';
import 'package:spendly/screens/home/widgets/quick_actions_row.dart';
import 'package:spendly/screens/home/widgets/recent_transactions_list.dart';

class MainScreen extends StatelessWidget {
  MainScreen({
    super.key,
    required this.myUser,
    this.onSwitchTab,
  });

  final MyUser myUser;
  final ValueChanged<int>? onSwitchTab;

  final ExpenseController expenseController = Get.find<ExpenseController>();
  final IncomeController incomeController = Get.find<IncomeController>();
  final LoanController loanController = Get.find<LoanController>();
  final BusinessHomeController businessController =
      Get.find<BusinessHomeController>();
  final PaymentController paymentController = Get.put(PaymentController());

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            businessController.fetchSummary(),
            loanController.fetchLoans(),
            paymentController.checkPremiumStatus(),
            expenseController.fetchExpenses(forceRefresh: true),
            incomeController.fetchIncomes(forceRefresh: true),
          ]);
        },
        child: AnimationLimiter(
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: AnimationConfiguration.toStaggeredList(
                duration: const Duration(milliseconds: 360),
                childAnimationBuilder: (widget) => SlideAnimation(
                  verticalOffset: 24.0,
                  child: FadeInAnimation(child: widget),
                ),
                children: [
                  HomeAppBar(myUser: myUser),
                  const SizedBox(height: 20),
                  const BalanceCard(),
                  const SizedBox(height: 20),
                  const QuickActionsRow(),
                  const SizedBox(height: 24),
                  HomeShortcutsGrid(
                    myUser: myUser,
                    onSwitchTab: onSwitchTab,
                  ),
                  const SizedBox(height: 24),
                  _buildOverviewHeader(context),
                  const SizedBox(height: 12),
                  OverviewCardsList(),
                  const SizedBox(height: 24),
                  _buildTransactionHeader(context),
                  const SizedBox(height: 12),
                  RecentTransactionsList(),
                  const SizedBox(height: 24),
                  Obx(() => paymentController.isPremium.value
                      ? const SizedBox.shrink()
                      : const PremiumInsightsBanner()),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverviewHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'overview'.tr,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).textTheme.titleLarge?.color,
          ),
        ),
        PressableScale(
          onTap: () => Get.toNamed(RoutesName.businessHome),
          child: Row(
            children: [
              Text(
                'view_all'.tr,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.indigo.shade600,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.arrow_forward_ios_rounded,
                  color: Colors.indigo.shade600, size: 10),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildTransactionHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          'recent_transactions'.tr,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).textTheme.titleLarge?.color,
          ),
        ),
        PressableScale(
          onTap: () => Get.toNamed(RoutesName.viewAllExpenses),
          child: Row(
            children: [
              Text(
                'view_history'.tr,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.indigo.shade600,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 2),
              Icon(Icons.arrow_forward_ios_rounded,
                  color: Colors.indigo.shade600, size: 10),
            ],
          ),
        ),
      ],
    );
  }
}
