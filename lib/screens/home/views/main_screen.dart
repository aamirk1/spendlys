import 'package:flutter/cupertino.dart';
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
import 'package:spendly/screens/home/widgets/overview_cards_list.dart';
import 'package:spendly/screens/home/widgets/premium_insights_banner.dart';
import 'package:spendly/screens/home/widgets/pressable_scale.dart';
import 'package:spendly/screens/home/widgets/quick_actions_row.dart';
import 'package:spendly/screens/home/widgets/recent_transactions_list.dart';
import 'package:spendly/widgets/app_guide_overlay.dart';
import 'package:spendly/widgets/voice_assistant_sheet.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({
    super.key,
    required this.myUser,
    this.onSwitchTab,
    this.fabKey,
    this.bottomNavKey,
    this.autoShowGuide = true,
  });

  final MyUser myUser;
  final ValueChanged<int>? onSwitchTab;
  final GlobalKey? fabKey;
  final GlobalKey? bottomNavKey;
  final bool autoShowGuide;

  @override
  State<MainScreen> createState() => MainScreenState();
}

class MainScreenState extends State<MainScreen> {
  final ExpenseController expenseController = Get.find<ExpenseController>();
  final IncomeController incomeController = Get.find<IncomeController>();
  final LoanController loanController = Get.find<LoanController>();
  final BusinessHomeController businessController =
      Get.find<BusinessHomeController>();
  final PaymentController paymentController = Get.put(PaymentController());

  final GlobalKey _balanceKey = GlobalKey();
  final GlobalKey _quickActionsKey = GlobalKey();
  final GlobalKey _overviewKey = GlobalKey();
  final GlobalKey _transactionsKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    if (widget.autoShowGuide) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        AppGuideTour.showIfFirstTime(
          context: context,
          tourId: 'home',
          steps: _buildGuideSteps(),
          delay: const Duration(milliseconds: 700),
        );
      });
    }
  }

  void showGuide() {
    AppGuideTour.start(
      context: context,
      tourId: 'home',
      steps: _buildGuideSteps(),
    );
  }

  List<GuideStep> _buildGuideSteps() {
    return [
      GuideStep(
        targetKey: _balanceKey,
        title: 'Balance & Period Summary',
        description:
            'View your net balance, income, expenses, and lent/borrowed totals. Tap the eye icon to hide amounts or switch between Week, Month, and Year.',
        icon: Icons.account_balance_wallet_rounded,
        accentColor: const Color(0xFF4A10E1),
        borderRadius: 28,
      ),
      GuideStep(
        targetKey: _quickActionsKey,
        title: 'Essential Quick Actions',
        description:
            'Jump straight to Add Income, Add Expense, Add Loan, Group Splits, or Business & Invoices—without digging through extra menus.',
        icon: Icons.bolt_rounded,
        accentColor: const Color(0xFF0284C7),
        borderRadius: 24,
      ),
      if (widget.fabKey != null)
        GuideStep(
          targetKey: widget.fabKey!,
          title: 'Quick Add (+) Menu',
          description:
              'Tap + anytime to open the radial menu and quickly add an Income, Expense, Loan, or Invoice from any tab.',
          icon: CupertinoIcons.add_circled_solid,
          accentColor: const Color(0xFF5F33E1),
          borderRadius: 32,
          targetPadding: const EdgeInsets.all(8),
        ),
      GuideStep(
        targetKey: _overviewKey,
        title: 'Live Overview Cards',
        description:
            'Swipe across to check Today\'s Income, Today\'s Expense, Pending Invoices, and Loans Due. Tap any card to open its full list.',
        icon: Icons.insights_rounded,
        accentColor: const Color(0xFF16A34A),
        borderRadius: 20,
      ),
      GuideStep(
        targetKey: _transactionsKey,
        title: 'Recent Transactions',
        description:
            'Your latest income and expense entries appear here. Tap View History above to browse or filter all records.',
        icon: Icons.receipt_long_rounded,
        accentColor: const Color(0xFFF97316),
        borderRadius: 20,
      ),
      if (widget.bottomNavKey != null)
        GuideStep(
          targetKey: widget.bottomNavKey!,
          title: 'Main Navigation Tabs',
          description:
              'Switch between Home, Business Center (invoices, quotations & stock), Global Ledger (all reports & exports), and Profile.',
          icon: Icons.dashboard_rounded,
          accentColor: const Color(0xFF4F46E5),
          borderRadius: 24,
          targetPadding: const EdgeInsets.all(2),
        ),
    ];
  }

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
                  HomeAppBar(
                    myUser: widget.myUser,
                    onShowGuide: showGuide,
                    onVoiceTap: () => VoiceAssistantSheet.show(
                      context,
                      onSwitchTab: widget.onSwitchTab,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildVoiceAssistantBanner(context),
                  const SizedBox(height: 16),
                  BalanceCard(key: _balanceKey),
                  const SizedBox(height: 20),
                  QuickActionsRow(
                    key: _quickActionsKey,
                    myUser: widget.myUser,
                    onSwitchTab: widget.onSwitchTab,
                  ),
                  const SizedBox(height: 24),
                  _buildOverviewHeader(context),
                  const SizedBox(height: 12),
                  OverviewCardsList(key: _overviewKey),
                  const SizedBox(height: 24),
                  _buildTransactionHeader(context),
                  const SizedBox(height: 12),
                  Container(
                    key: _transactionsKey,
                    child: RecentTransactionsList(),
                  ),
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

  Widget _buildVoiceAssistantBanner(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PressableScale(
      onTap: () => VoiceAssistantSheet.show(
        context,
        onSwitchTab: widget.onSwitchTab,
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: const Color(0xFF5F33E1).withValues(alpha: isDark ? 0.35 : 0.18),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF5F33E1).withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [Color(0xFF5F33E1), Color(0xFF1E60E6)],
                ),
              ),
              child: const Icon(Icons.mic_rounded, color: Colors.white, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bolkar Entry & Search',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).textTheme.titleMedium?.color,
                    ),
                  ),
                  Text(
                    'Speak: "200 chai", "Raju ko 500 udhar", or ask balance',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.graphic_eq_rounded,
              color: const Color(0xFF5F33E1).withValues(alpha: 0.85),
              size: 20,
            ),
          ],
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
