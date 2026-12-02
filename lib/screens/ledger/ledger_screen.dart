import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:spendly/controllers/ledger_controller.dart';
import 'package:spendly/controllers/payment_controller.dart';
import 'package:spendly/models/myuser.dart';
import 'package:spendly/res/components/customAppBar.dart';
import 'package:spendly/res/components/shimmer_loading.dart';
import 'package:spendly/screens/home/widgets/pressable_scale.dart';
import 'package:spendly/utils/colors.dart';
import 'package:spendly/utils/ledger_export_helper.dart';
import 'package:spendly/utils/utils.dart';
import 'package:spendly/widgets/animated_calendar_picker.dart';
import 'package:spendly/widgets/app_guide_overlay.dart';
import 'package:spendly/widgets/premium_dialogs.dart';

class LedgerScreen extends StatefulWidget {
  final MyUser myUser;

  const LedgerScreen({required this.myUser, super.key});

  @override
  State<LedgerScreen> createState() => LedgerScreenState();
}

class LedgerScreenState extends State<LedgerScreen> {
  final LedgerController controller = Get.put(LedgerController());
  final GlobalKey _typeSelectorKey = GlobalKey();
  final GlobalKey _filterKey = GlobalKey();
  final GlobalKey _pdfKey = GlobalKey();

  void showGuideIfFirstTime() {
    AppGuideTour.showIfFirstTime(
      context: context,
      tourId: 'ledger',
      steps: _buildGuideSteps(),
    );
  }

  void showGuide() {
    AppGuideTour.start(
      context: context,
      tourId: 'ledger',
      steps: _buildGuideSteps(),
    );
  }

  List<GuideStep> _buildGuideSteps() {
    return [
      GuideStep(
        targetKey: _typeSelectorKey,
        title: 'Switch Ledger Type',
        description:
            'Choose Business, Loans, or Expenses to view detailed entries and balances for each category.',
        icon: Icons.menu_book_rounded,
        accentColor: AppColors.primary,
        borderRadius: 14,
      ),
      GuideStep(
        targetKey: _filterKey,
        title: 'Filter Records',
        description:
            'Tap here to narrow down ledger entries by date range or status.',
        icon: Icons.filter_list_rounded,
        accentColor: AppColors.primary,
        borderRadius: 20,
      ),
      GuideStep(
        targetKey: _pdfKey,
        title: 'Export PDF & Excel',
        description:
            'Export your current ledger report to PDF or Excel to share or save for accounting.',
        icon: Icons.picture_as_pdf_rounded,
        accentColor: Colors.redAccent,
        borderRadius: 20,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: CustomAppBar(
        backgroundColor: AppColors.primary,
        title: "global_ledger".tr,
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline_rounded, color: Colors.white),
            tooltip: 'Screen Guide',
            onPressed: showGuide,
          ),
          IconButton(
            key: _filterKey,
            icon: const Icon(Icons.filter_list_rounded, color: Colors.white),
            onPressed: () => _showFilterSheet(context, controller),
          ),
          IconButton(
            key: _pdfKey,
            icon: const Icon(Icons.picture_as_pdf_rounded, color: Colors.white),
            tooltip: "export_pdf".tr,
            onPressed: () => _handleExport(controller, isPdf: true),
          ),
          IconButton(
            icon: const Icon(Icons.table_view_rounded, color: Colors.white),
            tooltip: "export_excel".tr,
            onPressed: () => _handleExport(controller, isPdf: false),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              key: _typeSelectorKey,
              child: _buildTypeSelector(controller, context),
            ),
            Obx(() => _buildSummaryBanner(controller, isDark)),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
              child: CupertinoSearchTextField(
                placeholder: "Search transactions...",
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.black87,
                  fontSize: 14,
                ),
                onChanged: (v) => controller.searchQuery.value = v,
              ),
            ),
            Obx(() => _buildActiveFilterChip(controller, isDark)),
            Expanded(
              child: Obx(() {
                if (controller.isLoading.value) {
                  return _buildShimmerList();
                }
                final type = controller.selectedType.value;
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 280),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.03, 0),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: KeyedSubtree(
                    key: ValueKey(type),
                    child: RefreshIndicator(
                      color: AppColors.primary,
                      onRefresh: controller.fetchData,
                      child: _buildActiveLedgerList(type, controller, context),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActiveLedgerList(
      LedgerType type, LedgerController controller, BuildContext context) {
    switch (type) {
      case LedgerType.business:
        return _buildBusinessLedger(controller, context);
      case LedgerType.loan:
        return _buildLoanLedger(controller, context);
      case LedgerType.expense:
        return _buildExpenseLedger(controller, context);
    }
  }

  Widget _buildShimmerList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: 5,
      itemBuilder: (_, __) => const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: ShimmerLoading(
          width: double.infinity,
          height: 82,
          borderRadius: 18,
        ),
      ),
    );
  }

  Widget _buildTypeSelector(LedgerController controller, BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.06)
            : AppColors.primary.withOpacity(0.08),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Obx(() => Row(
            children: [
              _typeButton(
                controller,
                LedgerType.business,
                "business".tr,
                Icons.business_center_rounded,
                controller.filteredBusiness.length,
                context,
              ),
              _typeButton(
                controller,
                LedgerType.loan,
                "loans".tr,
                Icons.handshake_rounded,
                controller.filteredLoans.length,
                context,
              ),
              _typeButton(
                controller,
                LedgerType.expense,
                "expenses".tr,
                Icons.account_balance_wallet_rounded,
                controller.filteredExpenses.length,
                context,
              ),
            ],
          )),
    );
  }

  Widget _typeButton(
    LedgerController controller,
    LedgerType type,
    String label,
    IconData icon,
    int count,
    BuildContext context,
  ) {
    final isSelected = controller.selectedType.value == type;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Expanded(
      child: PressableScale(
        onTap: () => controller.setType(type),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
          decoration: BoxDecoration(
            gradient: isSelected
                ? const LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : null,
            color: isSelected ? null : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.28),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    )
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                color: isSelected
                    ? Colors.white
                    : (isDark ? Colors.white60 : Colors.grey.shade600),
                size: 19,
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isSelected
                            ? Colors.white
                            : (isDark ? Colors.white70 : Colors.grey.shade700),
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white.withOpacity(0.22)
                          : AppColors.primary.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? Colors.white : AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryBanner(LedgerController controller, bool isDark) {
    final type = controller.selectedType.value;
    String leftLabel = '';
    double leftValue = 0;
    String midLabel = '';
    double midValue = 0;
    String rightLabel = '';
    double rightValue = 0;
    List<Color> gradientColors = const [Color(0xFF4A10E1), Color(0xFF1E60E6)];

    switch (type) {
      case LedgerType.business:
        final items = controller.filteredBusiness;
        double billed = 0;
        double paid = 0;
        for (final inv in items) {
          final amt = double.tryParse((inv['total'] ?? 0).toString()) ?? 0.0;
          billed += amt;
          if ((inv['status'] ?? '').toString().toLowerCase() == 'paid') {
            paid += amt;
          }
        }
        leftLabel = 'Total Billed';
        leftValue = billed;
        midLabel = 'Paid';
        midValue = paid;
        rightLabel = 'Pending';
        rightValue = (billed - paid).clamp(0.0, double.infinity);
        gradientColors = const [Color(0xFF2563EB), Color(0xFF4F46E5)];
        break;
      case LedgerType.loan:
        final loans = controller.filteredLoans;
        double lent = 0;
        double borrowed = 0;
        for (final l in loans) {
          final amt = (l.amount as num?)?.toDouble() ?? 0.0;
          if (l.type.toString().toLowerCase() == 'lent') {
            lent += amt;
          } else {
            borrowed += amt;
          }
        }
        leftLabel = 'Lent';
        leftValue = lent;
        midLabel = 'Borrowed';
        midValue = borrowed;
        rightLabel = 'Net';
        rightValue = lent - borrowed;
        gradientColors = const [Color(0xFF5F33E1), Color(0xFF7C3AED)];
        break;
      case LedgerType.expense:
        final items = controller.filteredExpenses;
        double income = 0;
        double expense = 0;
        for (final item in items) {
          final amt = double.tryParse((item['amount'] ?? 0).toString()) ?? 0.0;
          if (item['ledgerType'] == 'INCOME') {
            income += amt;
          } else {
            expense += amt;
          }
        }
        leftLabel = 'Income';
        leftValue = income;
        midLabel = 'Expense';
        midValue = expense;
        rightLabel = 'Balance';
        rightValue = income - expense;
        gradientColors = const [Color(0xFF0F766E), Color(0xFF0284C7)];
        break;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: gradientColors.first.withOpacity(isDark ? 0.22 : 0.25),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          _summaryMetric(leftLabel, leftValue),
          _summaryDivider(),
          _summaryMetric(midLabel, midValue),
          _summaryDivider(),
          _summaryMetric(rightLabel, rightValue),
        ],
      ),
    );
  }

  Widget _summaryDivider() {
    return Container(
      width: 1,
      height: 30,
      color: Colors.white24,
      margin: const EdgeInsets.symmetric(horizontal: 8),
    );
  }

  Widget _summaryMetric(String label, double value) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: value),
            duration: const Duration(milliseconds: 460),
            curve: Curves.easeOutCubic,
            builder: (_, val, __) => Text(
              '₹${NumberFormat('#,##,##0').format(val)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14.5,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveFilterChip(LedgerController controller, bool isDark) {
    final range = controller.dateRange.value;
    final quick = controller.selectedQuickFilter.value;
    final hasFilter = range != null && quick != 'all';

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      child: hasFilter
          ? Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(isDark ? 0.2 : 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.date_range_rounded,
                            size: 14, color: AppColors.primary),
                        const SizedBox(width: 6),
                        Text(
                          '${DateFormat('dd MMM').format(range.start)} - ${DateFormat('dd MMM yyyy').format(range.end)}',
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(width: 6),
                        GestureDetector(
                          onTap: () => controller.applyQuickFilter('all'),
                          child: const Icon(Icons.close_rounded,
                              size: 15, color: AppColors.primary),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            )
          : const SizedBox.shrink(),
    );
  }

  Widget _buildBusinessLedger(
      LedgerController controller, BuildContext context) {
    final list = controller.filteredBusiness;
    if (list.isEmpty) return _emptyState("no_business_records".tr, context);
    return AnimationLimiter(
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
        itemCount: list.length,
        itemBuilder: (context, index) {
          final inv = list[index];
          final status = (inv['status'] ?? 'PENDING').toString();
          final isPaid = status.toLowerCase() == 'paid';
          final amount =
              "₹${double.parse((inv['total'] ?? 0).toString()).toStringAsFixed(2)}";
          return AnimationConfiguration.staggeredList(
            position: index,
            duration: const Duration(milliseconds: 320),
            child: SlideAnimation(
              verticalOffset: 20,
              child: FadeInAnimation(
                child: _ledgerCard(
                  title: inv['invoice_number'] ?? "INV-???",
                  subtitle:
                      inv['resolved_customer_name'] ?? "unknown_customer".tr,
                  amount: amount,
                  date: inv['date']?.toString(),
                  status: status.toUpperCase(),
                  icon: Icons.receipt_long_rounded,
                  color: isPaid ? Colors.green : Colors.blue,
                  context: context,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLoanLedger(LedgerController controller, BuildContext context) {
    final allLoans = controller.filteredLoans;
    if (allLoans.isEmpty) return _emptyState("no_loan_records".tr, context);

    return AnimationLimiter(
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
        itemCount: allLoans.length,
        itemBuilder: (context, index) {
          final loan = allLoans[index];
          final isLent = loan.type == 'Lent' || loan.type == 'lent';
          final amount =
              "₹${double.parse((loan.amount ?? 0).toString()).toStringAsFixed(2)}";
          return AnimationConfiguration.staggeredList(
            position: index,
            duration: const Duration(milliseconds: 320),
            child: SlideAnimation(
              verticalOffset: 20,
              child: FadeInAnimation(
                child: _ledgerCard(
                  title: loan.personName,
                  subtitle:
                      isLent ? "lent_money_msg".tr : "borrowed_money_msg".tr,
                  amount: amount,
                  date: loan.date.toIso8601String(),
                  status: isLent ? "lent_caps".tr : "borrowed_caps".tr,
                  icon: isLent
                      ? Icons.call_made_rounded
                      : Icons.call_received_rounded,
                  color: isLent ? Colors.orange : Colors.deepPurple,
                  context: context,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildExpenseLedger(
      LedgerController controller, BuildContext context) {
    final all = controller.filteredExpenses;

    if (all.isEmpty) return _emptyState("no_transaction_records".tr, context);

    return AnimationLimiter(
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
        itemCount: all.length,
        itemBuilder: (context, index) {
          final item = all[index];
          final isIncome = item['ledgerType'] == 'INCOME';
          final amount =
              "₹${double.parse((item['amount'] ?? 0).toString()).toStringAsFixed(2)}";
          return AnimationConfiguration.staggeredList(
            position: index,
            duration: const Duration(milliseconds: 320),
            child: SlideAnimation(
              verticalOffset: 20,
              child: FadeInAnimation(
                child: _ledgerCard(
                  title: item['description'] ?? item['category'] ?? "Transaction",
                  subtitle: item['category'] ?? "",
                  amount: amount,
                  date: item['date'].toString(),
                  status: isIncome ? "income_caps".tr : "expense_caps".tr,
                  icon: isIncome
                      ? Icons.south_west_rounded
                      : Icons.north_east_rounded,
                  color: isIncome ? Colors.green : Colors.redAccent,
                  context: context,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _ledgerCard({
    required String title,
    required String subtitle,
    required String amount,
    String? date,
    String? status,
    required IconData icon,
    required Color color,
    required BuildContext context,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    String formattedDate = "N/A";
    if (date != null) {
      try {
        formattedDate = DateFormat('dd MMM yyyy').format(DateTime.parse(date));
      } catch (_) {}
    }

    return PressableScale(
      onTap: () => _showDetailPreview(
        context: context,
        title: title,
        subtitle: subtitle,
        amount: amount,
        formattedDate: formattedDate,
        status: status,
        icon: icon,
        color: color,
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color:
                isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade100,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.16 : 0.03),
              blurRadius: 12,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withOpacity(isDark ? 0.2 : 0.12),
                borderRadius: BorderRadius.circular(13),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14.5,
                      color: theme.textTheme.bodyLarge?.color,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: theme.textTheme.bodySmall?.color,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      if (status != null && status.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            status,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: color,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  amount,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: color,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  formattedDate,
                  style: TextStyle(
                    color: theme.textTheme.bodySmall?.color?.withOpacity(0.6),
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _showDetailPreview({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String amount,
    required String formattedDate,
    String? status,
    required IconData icon,
    required Color color,
  }) {
    final theme = Theme.of(context);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: color, size: 24),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ],
                  ),
                ),
                Text(
                  amount,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Date', style: theme.textTheme.bodySmall),
                Text(
                  formattedDate,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            if (status != null && status.isNotEmpty) ...[
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Type / Status', style: theme.textTheme.bodySmall),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: color,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _emptyState(String message, BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      children: [
        const SizedBox(height: 90),
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.layers_clear_outlined,
                  size: 52,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                message,
                style: TextStyle(
                  color: Theme.of(context).disabledColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _handleExport(LedgerController controller,
      {required bool isPdf}) async {
    // Premium Check
    final paymentController = Get.put(PaymentController());
    if (!paymentController.isPremium.value) {
      PremiumDialogs.showPremiumRequiredDialog();
      return;
    }

    List data = [];
    switch (controller.selectedType.value) {
      case LedgerType.business:
        data = controller.invoices;
        break;
      case LedgerType.loan:
        data = [
          ...controller.loanController.borrowed,
          ...controller.loanController.lent
        ];
        break;
      case LedgerType.expense:
        final incomes = controller.incomeController.incomeList
            .map((e) => {...e, 'type': 'INCOME'})
            .toList();
        final expenses = controller.expenseController.expensesList
            .map((e) => {...e, 'type': 'EXPENSE'})
            .toList();
        data = [...incomes, ...expenses];
        data.sort(
            (a, b) => (b['date'] as DateTime).compareTo(a['date'] as DateTime));
        break;
    }

    if (data.isEmpty) {
      Utils.showSnackbar(
          "Export Failed", "No data available to export for this ledger.");
      return;
    }

    // Show loading dialog only during data processing phase
    Get.dialog(
      const Center(child: CircularProgressIndicator()),
      barrierDismissible: false,
    );

    try {
      if (isPdf) {
        final pdfData = await LedgerExportHelper.generatePdfData(
          type: controller.selectedType.value,
          data: data,
        );
        Get.back(); // Close dialog before opening print preview
        await LedgerExportHelper.showPrintPreview(
            pdfData, controller.selectedType.value);
      } else {
        final csvPath = await LedgerExportHelper.generateCsvFile(
          type: controller.selectedType.value,
          data: data,
        );
        Get.back(); // Close dialog before opening share sheet
        await LedgerExportHelper.showShareSheet(
            csvPath, controller.selectedType.value);
      }
    } catch (e) {
      if (Get.isDialogOpen ?? false) Get.back();
      debugPrint('Ledger export error: $e');
      Utils.showSnackbar("Error", "Export failed: $e");
    }
  }

  void _showFilterSheet(BuildContext context, LedgerController controller) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Global Filters",
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).textTheme.titleLarge?.color)),
            const SizedBox(height: 20),
            Text("Quick Date Filters",
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).textTheme.bodySmall?.color)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _buildQuickFilterChip(context, controller, 'all', 'All Time'),
                _buildQuickFilterChip(context, controller, '1m', '1 Month'),
                _buildQuickFilterChip(context, controller, '3m', '3 Months'),
                _buildQuickFilterChip(context, controller, '6m', '6 Months'),
                _buildQuickFilterChip(context, controller, '1y', '1 Year'),
              ],
            ),
            const SizedBox(height: 20),
            Text("Custom Date Range",
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).textTheme.bodySmall?.color)),
            const SizedBox(height: 10),
            Obx(() => ListTile(
                  leading: const Icon(Icons.calendar_month,
                      color: AppColors.primary),
                  title: Text(controller.dateRange.value == null
                      ? "All Time"
                      : "${DateFormat('dd MMM').format(controller.dateRange.value!.start)} - ${DateFormat('dd MMM yyyy').format(controller.dateRange.value!.end)}"),
                  trailing: controller.dateRange.value != null
                      ? IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () => controller.applyQuickFilter('all'),
                        )
                      : null,
                  tileColor: AppColors.primary.withOpacity(0.05),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  onTap: () async {
                    final picked = await AnimatedCalendarPicker.showDateRange(
                      context: context,
                      firstDate: DateTime(2015),
                      lastDate: DateTime.now(),
                      initialRange: controller.dateRange.value,
                      title: 'Ledger Date Range',
                    );
                    if (picked != null) {
                      controller.dateRange.value = picked;
                      controller.selectedQuickFilter.value = 'custom';
                    }
                  },
                )),
            const SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () => Get.back(),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12))),
                child: const Text("APPLY FILTERS",
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickFilterChip(BuildContext context,
      LedgerController controller, String value, String label) {
    return Obx(() {
      final isSelected = controller.selectedQuickFilter.value == value;
      final theme = Theme.of(context);
      return ChoiceChip(
        label: Text(
          label,
          style: TextStyle(
            color: isSelected
                ? Colors.white
                : (theme.textTheme.bodyMedium?.color ?? Colors.black87),
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        selected: isSelected,
        selectedColor: AppColors.primary,
        backgroundColor: theme.cardColor,
        checkmarkColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: isSelected ? AppColors.primary : theme.dividerColor,
          ),
        ),
        onSelected: (selected) {
          if (selected) {
            controller.applyQuickFilter(value);
          }
        },
      );
    });
  }
}
