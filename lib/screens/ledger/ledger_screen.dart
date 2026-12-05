import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:spendly/controllers/ledger_controller.dart';
import 'package:spendly/controllers/payment_controller.dart';
import 'package:spendly/models/loan_modal.dart';
import 'package:spendly/models/myuser.dart';
import 'package:spendly/res/components/customAppBar.dart';
import 'package:spendly/res/components/shimmer_loading.dart';
import 'package:spendly/screens/add_lend_borrow/loan_detail_screen.dart';
import 'package:spendly/screens/home/widgets/pressable_scale.dart';
import 'package:spendly/utils/colors.dart';
import 'package:spendly/utils/ledger_export_helper.dart';
import 'package:spendly/utils/utils.dart';
import 'package:spendly/widgets/animated_calendar_picker.dart';
import 'package:spendly/widgets/app_guide_overlay.dart';
import 'package:spendly/widgets/edit_transaction_sheet.dart';
import 'package:spendly/widgets/premium_dialogs.dart';
import 'package:spendly/widgets/voice_search_mic_button.dart';

class LedgerScreen extends StatefulWidget {
  final MyUser myUser;

  const LedgerScreen({required this.myUser, super.key});

  @override
  State<LedgerScreen> createState() => LedgerScreenState();
}

class LedgerScreenState extends State<LedgerScreen> {
  final LedgerController controller = Get.put(LedgerController());
  late final TextEditingController _searchController;
  Worker? _searchSyncWorker;
  final GlobalKey _typeSelectorKey = GlobalKey();
  final GlobalKey _filterKey = GlobalKey();
  final GlobalKey _pdfKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: controller.searchQuery.value);
    _searchSyncWorker = ever<String>(controller.searchQuery, (val) {
      if (_searchController.text != val) {
        _searchController.text = val;
        _searchController.selection = TextSelection.fromPosition(
          TextPosition(offset: val.length),
        );
      }
    });
  }

  @override
  void dispose() {
    _searchSyncWorker?.dispose();
    _searchController.dispose();
    super.dispose();
  }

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
    final appBarIconColor = theme.appBarTheme.foregroundColor ??
        (isDark ? Colors.white : Colors.black87);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: CustomAppBar(
        backgroundColor: theme.cardColor,
        foregroundColor: appBarIconColor,
        title: "global_ledger".tr,
        actions: [
          IconButton(
            icon: Icon(Icons.help_outline_rounded, color: appBarIconColor),
            tooltip: 'Screen Guide',
            onPressed: showGuide,
          ),
          IconButton(
            key: _filterKey,
            icon: Icon(Icons.filter_list_rounded, color: appBarIconColor),
            onPressed: () => _showFilterSheet(context, controller),
          ),
          IconButton(
            key: _pdfKey,
            icon: Icon(Icons.picture_as_pdf_rounded, color: appBarIconColor),
            tooltip: "export_pdf".tr,
            onPressed: () => _handleExport(controller, isPdf: true),
          ),
          IconButton(
            icon: Icon(Icons.table_view_rounded, color: appBarIconColor),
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
              child: Row(
                children: [
                  Expanded(
                    child: CupertinoSearchTextField(
                      controller: _searchController,
                      placeholder: "Search name, invoice, category, mode...",
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.black87,
                        fontSize: 13.5,
                      ),
                      onChanged: (v) => controller.searchQuery.value = v,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    decoration: BoxDecoration(
                      color: theme.cardColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: isDark
                            ? Colors.white.withValues(alpha: 0.08)
                            : Colors.grey.shade200,
                      ),
                    ),
                    child: VoiceSearchMicButton(
                      hintTitle: 'Speak to Search Ledger',
                      onSearchText: (text) {
                        _searchController.text = text;
                        controller.searchQuery.value = text;
                      },
                    ),
                  ),
                ],
              ),
            ),
            Obx(() => _buildStatusFilterBar(controller, isDark)),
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
                      onRefresh: () => controller.fetchData(forceRefresh: true),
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
    double progressRatio = 0;
    String progressLabel = '';
    String badgeText = '';
    List<Color> gradientColors = const [Color(0xFF4A10E1), Color(0xFF1E60E6)];

    switch (type) {
      case LedgerType.business:
        final items = controller.filteredBusiness;
        double billed = 0;
        double paid = 0;
        int paidCount = 0;
        int unpaidCount = 0;
        for (final inv in items) {
          final amt = double.tryParse((inv['total'] ?? 0).toString()) ?? 0.0;
          final paidAmt =
              double.tryParse((inv['paid_amount'] ?? 0).toString()) ?? 0.0;
          final norm = controller.normalizeBusinessStatus(inv);
          billed += amt;
          if (norm == 'paid') {
            paid += amt;
            paidCount++;
          } else {
            paid += paidAmt.clamp(0.0, amt);
            unpaidCount++;
          }
        }
        final pending = (billed - paid).clamp(0.0, double.infinity);
        leftLabel = 'Total Billed';
        leftValue = billed;
        midLabel = 'Collected';
        midValue = paid;
        rightLabel = 'Pending';
        rightValue = pending;
        progressRatio = billed > 0 ? (paid / billed).clamp(0.0, 1.0) : 0.0;
        progressLabel = '${(progressRatio * 100).round()}% Collected';
        badgeText = '$paidCount Paid • $unpaidCount Due';
        gradientColors = const [Color(0xFF1E3A8A), Color(0xFF3B82F6)];
        break;
      case LedgerType.loan:
        final loans = controller.filteredLoans;
        double lent = 0;
        double borrowed = 0;
        double totalLoanAmt = 0;
        double totalPaidAmt = 0;
        int paidCount = 0;
        int unpaidCount = 0;
        for (final l in loans) {
          final amt = (l.amount as num?)?.toDouble() ?? 0.0;
          final paid = (l.paidAmount.value as num?)?.toDouble() ?? 0.0;
          final rem = (amt - paid).clamp(0.0, amt);
          totalLoanAmt += amt;
          totalPaidAmt += paid.clamp(0.0, amt);
          if (l.type.toString().toLowerCase() == 'lent') {
            lent += rem;
          } else {
            borrowed += rem;
          }
          if (controller.normalizeLoanStatus(l) == 'paid') {
            paidCount++;
          } else {
            unpaidCount++;
          }
        }
        leftLabel = 'To Receive';
        leftValue = lent;
        midLabel = 'To Pay';
        midValue = borrowed;
        rightLabel = 'Settled';
        rightValue = totalPaidAmt;
        progressRatio = totalLoanAmt > 0
            ? (totalPaidAmt / totalLoanAmt).clamp(0.0, 1.0)
            : 0.0;
        progressLabel = '${(progressRatio * 100).round()}% Settled';
        badgeText = '$paidCount Paid • $unpaidCount Open';
        gradientColors = const [Color(0xFF311068), Color(0xFF5F33E1)];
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
        leftLabel = 'Income (+)';
        leftValue = income;
        midLabel = 'Expense (-)';
        midValue = expense;
        rightLabel = 'Net Balance';
        rightValue = income - expense;
        progressRatio = income > 0
            ? ((income - expense).clamp(0.0, income) / income).clamp(0.0, 1.0)
            : 0.0;
        progressLabel = income > 0
            ? '${(progressRatio * 100).round()}% Retained'
            : 'Cash Flow';
        badgeText = '${items.length} Entries';
        gradientColors = const [Color(0xFF064E3B), Color(0xFF0284C7)];
        break;
    }

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 2),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: gradientColors.last.withValues(alpha: isDark ? 0.25 : 0.28),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Positioned(
              right: -28,
              top: -28,
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            Positioned(
              left: -18,
              bottom: -36,
              child: Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: Column(
                children: [
                  Row(
                    children: [
                      _summaryMetric(leftLabel, leftValue),
                      _summaryDivider(),
                      _summaryMetric(midLabel, midValue),
                      _summaryDivider(),
                      _summaryMetric(rightLabel, rightValue),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        progressLabel,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          badgeText,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Container(
                      height: 5,
                      width: double.infinity,
                      color: Colors.white.withValues(alpha: 0.18),
                      alignment: Alignment.centerLeft,
                      child: AnimatedFractionallySizedBox(
                        duration: const Duration(milliseconds: 420),
                        curve: Curves.easeOutCubic,
                        widthFactor: progressRatio,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusFilterBar(LedgerController controller, bool isDark) {
    final type = controller.selectedType.value;
    final active = controller.statusFilter.value;

    List<Map<String, dynamic>> pills;
    if (type == LedgerType.expense) {
      final counts = controller.expenseTypeCounts;
      pills = [
        {
          'key': 'all',
          'label': 'All',
          'count': counts['all'] ?? 0,
          'dot': AppColors.primary
        },
        {
          'key': 'income',
          'label': 'Credit (+)',
          'count': counts['income'] ?? 0,
          'dot': const Color(0xFF16A34A)
        },
        {
          'key': 'expense',
          'label': 'Debit (-)',
          'count': counts['expense'] ?? 0,
          'dot': const Color(0xFFDC2626)
        },
      ];
    } else {
      final counts = type == LedgerType.loan
          ? controller.loanStatusCounts
          : controller.businessStatusCounts;
      pills = [
        {
          'key': 'all',
          'label': 'All',
          'count': counts['all'] ?? 0,
          'dot': AppColors.primary
        },
        {
          'key': 'unpaid',
          'label': 'Unpaid',
          'count': counts['unpaid'] ?? 0,
          'dot': const Color(0xFFDC2626)
        },
        {
          'key': 'partial',
          'label': 'Partial',
          'count': counts['partial'] ?? 0,
          'dot': const Color(0xFFD97706)
        },
        {
          'key': 'paid',
          'label': 'Paid',
          'count': counts['paid'] ?? 0,
          'dot': const Color(0xFF16A34A)
        },
      ];
    }

    return SizedBox(
      height: 38,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: pills.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, idx) {
          final pill = pills[idx];
          final String key = pill['key'] as String;
          final String label = pill['label'] as String;
          final int count = pill['count'] as int;
          final Color dotColor = pill['dot'] as Color;
          final bool isSelected = active == key;

          return PressableScale(
            onTap: () => controller.statusFilter.value = key,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected
                    ? dotColor
                    : (isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : Colors.white),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected
                      ? dotColor
                      : (isDark
                          ? Colors.white.withValues(alpha: 0.1)
                          : Colors.grey.shade200),
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: dotColor.withValues(alpha: 0.25),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      color: isSelected ? Colors.white : dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? Colors.white
                          : (isDark ? Colors.white70 : Colors.grey.shade800),
                    ),
                  ),
                  const SizedBox(width: 5),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? Colors.white.withValues(alpha: 0.24)
                          : dotColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: isSelected ? Colors.white : dotColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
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
    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final inv = list[index];
        final normStatus = controller.normalizeBusinessStatus(inv);
        final double total =
            double.tryParse((inv['total'] ?? 0).toString()) ?? 0.0;
        final double paidAmt =
            double.tryParse((inv['paid_amount'] ?? 0).toString()) ??
                (normStatus == 'paid' ? total : 0.0);
        final double remaining = (total - paidAmt).clamp(0.0, total);
        final String statusLabel = normStatus == 'paid'
            ? 'PAID'
            : (normStatus == 'partial' ? 'PARTIAL' : 'UNPAID');
        final Color statusColor = _statusColor(normStatus);
        final double? progress =
            (normStatus == 'partial' && total > 0) ? paidAmt / total : null;

        return _ledgerCard(
          title: inv['invoice_number'] ?? "INV-???",
          subtitle: inv['resolved_customer_name'] ?? "unknown_customer".tr,
          amount: "₹${NumberFormat('#,##,##0.##').format(total)}",
          balanceHint: normStatus == 'paid'
              ? 'Settled'
              : 'Due ₹${NumberFormat('#,##,##0.##').format(remaining)}',
          date: inv['date']?.toString(),
          status: statusLabel,
          statusColor: statusColor,
          icon: normStatus == 'paid'
              ? Icons.verified_rounded
              : Icons.receipt_long_rounded,
          accentColor: statusColor,
          progress: progress,
          context: context,
          onTap: () => _showDetailPreview(
            context: context,
            title: inv['invoice_number'] ?? "INV-???",
            subtitle: inv['resolved_customer_name'] ?? "unknown_customer".tr,
            amount: "₹${NumberFormat('#,##,##0.##').format(total)}",
            totalAmount: total,
            paidAmount: normStatus == 'paid' ? total : paidAmt,
            remainingAmount: remaining,
            date: inv['date']?.toString(),
            status: statusLabel,
            statusColor: statusColor,
            icon: Icons.receipt_long_rounded,
          ),
        );
      },
    );
  }

  Widget _buildLoanLedger(LedgerController controller, BuildContext context) {
    final allLoans = controller.filteredLoans;
    if (allLoans.isEmpty) return _emptyState("no_loan_records".tr, context);

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: allLoans.length,
      itemBuilder: (context, index) {
        final Loan loan = allLoans[index] as Loan;
        final isLent = loan.type.toLowerCase() == 'lent';
        final normStatus = controller.normalizeLoanStatus(loan);
        final double total = loan.amount;
        final double paid = loan.paidAmount.value;
        final double remaining = (total - paid).clamp(0.0, total);
        final bool isOverdue = normStatus != 'paid' &&
            loan.expectedReturnDate != null &&
            DateTime(
              loan.expectedReturnDate!.year,
              loan.expectedReturnDate!.month,
              loan.expectedReturnDate!.day,
            ).isBefore(today);

        final String statusLabel = normStatus == 'paid'
            ? 'PAID'
            : (isOverdue
                ? 'OVERDUE'
                : (normStatus == 'partial' ? 'PARTIAL' : 'UNPAID'));
        final Color statusColor =
            isOverdue ? const Color(0xFFB91C1C) : _statusColor(normStatus);
        final Color directionColor =
            isLent ? const Color(0xFF0F766E) : const Color(0xFF5F33E1);

        final String directionLabel = isLent ? 'You Lent' : 'You Borrowed';
        final String modePart =
            (loan.paymentMode != null && loan.paymentMode!.isNotEmpty)
                ? ' • ${loan.paymentMode}'
                : '';
        final double? progress =
            (normStatus == 'partial' && total > 0) ? paid / total : null;

        return _ledgerCard(
          title: loan.personName,
          subtitle: '$directionLabel$modePart',
          amount: "₹${NumberFormat('#,##,##0.##').format(total)}",
          balanceHint: normStatus == 'paid'
              ? 'Settled'
              : 'Due ₹${NumberFormat('#,##,##0.##').format(remaining)}',
          date: loan.date.toIso8601String(),
          status: statusLabel,
          statusColor: statusColor,
          icon: isLent ? Icons.call_made_rounded : Icons.call_received_rounded,
          accentColor: directionColor,
          progress: progress,
          context: context,
          onTap: () => _showDetailPreview(
            context: context,
            title: loan.personName,
            subtitle: '$directionLabel$modePart',
            amount: "₹${NumberFormat('#,##,##0.##').format(total)}",
            totalAmount: total,
            paidAmount: paid,
            remainingAmount: remaining,
            date: loan.date.toIso8601String(),
            dueDate: loan.expectedReturnDate,
            paymentMode: loan.paymentMode,
            note: loan.reason,
            status: statusLabel,
            statusColor: statusColor,
            icon:
                isLent ? Icons.call_made_rounded : Icons.call_received_rounded,
            actionLabel: 'Open Loan Details',
            onAction: () {
              Navigator.of(context).pop();
              Get.to(() => LoanDetailScreen(
                    loan: loan,
                    controller: controller.loanController,
                  ));
            },
          ),
        );
      },
    );
  }

  Widget _buildExpenseLedger(
      LedgerController controller, BuildContext context) {
    final all = controller.filteredExpenses;

    if (all.isEmpty) return _emptyState("no_transaction_records".tr, context);

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: all.length,
      itemBuilder: (context, index) {
        final item = Map<String, dynamic>.from(all[index] as Map);
        final isIncome = item['ledgerType'] == 'INCOME';
        final double rawAmt =
            double.tryParse((item['amount'] ?? 0).toString()) ?? 0.0;
        final String sign = isIncome ? '+' : '-';
        final Color txColor =
            isIncome ? const Color(0xFF16A34A) : const Color(0xFFDC2626);
        final String mode = item['payment_mode']?.toString() ?? 'Cash';
        final String cat = item['category']?.toString() ?? 'General';
        final String title =
            (item['description']?.toString().trim().isNotEmpty ?? false)
                ? item['description'].toString()
                : cat;

        return _ledgerCard(
          title: title,
          subtitle: '$cat • $mode',
          amount: "$sign ₹${NumberFormat('#,##,##0.##').format(rawAmt)}",
          balanceHint: mode,
          date: item['date'].toString(),
          status: isIncome ? 'CREDIT' : 'DEBIT',
          statusColor: txColor,
          icon: isIncome ? Icons.south_west_rounded : Icons.north_east_rounded,
          accentColor: txColor,
          context: context,
          onTap: () => _showDetailPreview(
            context: context,
            title: title,
            subtitle: cat,
            amount: "$sign ₹${NumberFormat('#,##,##0.##').format(rawAmt)}",
            date: item['date'].toString(),
            paymentMode: mode,
            status: isIncome ? 'CREDIT' : 'DEBIT',
            statusColor: txColor,
            icon:
                isIncome ? Icons.south_west_rounded : Icons.north_east_rounded,
            actionLabel: isIncome ? 'Edit Income' : 'Edit Expense',
            onAction: () {
              Navigator.of(context).pop();
              showEditTransactionSheet(
                context: context,
                transaction: item,
                isExpense: !isIncome,
                sortedCategories: isIncome
                    ? controller.incomeController.sortedIncomeCategories
                    : controller.expenseController.sortedExpenseCategories,
                categoryUsageCounts: isIncome
                    ? controller.incomeController.categoryUsageCounts
                    : controller.expenseController.categoryUsageCounts,
                paymentModes: isIncome
                    ? controller.incomeController.paymentModes
                    : controller.expenseController.paymentModes,
                onSave: (id, updatedData) => isIncome
                    ? controller.incomeController.updateIncome(id, updatedData)
                    : controller.expenseController
                        .updateExpense(id, updatedData),
              );
            },
          ),
        );
      },
    );
  }

  Color _statusColor(String normalizedStatus) {
    switch (normalizedStatus) {
      case 'paid':
        return const Color(0xFF16A34A);
      case 'partial':
        return const Color(0xFFD97706);
      default:
        return const Color(0xFFDC2626);
    }
  }

  Widget _ledgerCard({
    required String title,
    required String subtitle,
    required String amount,
    String? balanceHint,
    String? date,
    required String status,
    required Color statusColor,
    required IconData icon,
    required Color accentColor,
    double? progress,
    required BuildContext context,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    String formattedDate = "N/A";
    if (date != null) {
      try {
        formattedDate = DateFormat('dd MMM yyyy').format(DateTime.parse(date));
      } catch (_) {}
    }

    final bool isPaid = status == 'PAID' || status == 'CREDIT';

    return PressableScale(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isPaid
                ? (isDark
                    ? Colors.white.withValues(alpha: 0.06)
                    : Colors.grey.shade100)
                : statusColor.withValues(alpha: isDark ? 0.28 : 0.22),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.16 : 0.03),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4.5, color: statusColor),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 42,
                              height: 42,
                              decoration: BoxDecoration(
                                color: accentColor.withValues(
                                    alpha: isDark ? 0.2 : 0.11),
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Icon(icon, color: accentColor, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14.5,
                                            color: theme
                                                .textTheme.bodyLarge?.color,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      _statusBadge(status, statusColor, isDark),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          subtitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: theme
                                                .textTheme.bodySmall?.color,
                                            fontSize: 11.5,
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 5),
                                        child: Text(
                                          '•',
                                          style: TextStyle(
                                            fontSize: 10,
                                            color: Colors.grey.shade400,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        formattedDate,
                                        style: TextStyle(
                                          color: theme
                                              .textTheme.bodySmall?.color
                                              ?.withValues(alpha: 0.7),
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  amount,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                    color:
                                        status == 'CREDIT' || status == 'DEBIT'
                                            ? accentColor
                                            : theme.textTheme.bodyLarge?.color,
                                  ),
                                ),
                                if (balanceHint != null &&
                                    balanceHint.isNotEmpty) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    balanceHint,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: status == 'PAID'
                                          ? const Color(0xFF16A34A)
                                          : (status == 'CREDIT' ||
                                                  status == 'DEBIT'
                                              ? theme.textTheme.bodySmall?.color
                                                  ?.withValues(alpha: 0.7)
                                              : statusColor),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                        ),
                        if (progress != null) ...[
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress.clamp(0.0, 1.0),
                              minHeight: 4,
                              backgroundColor:
                                  statusColor.withValues(alpha: 0.14),
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(statusColor),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statusBadge(String label, Color color, bool isDark) {
    final IconData? badgeIcon = label == 'PAID'
        ? Icons.check_circle_rounded
        : (label == 'OVERDUE'
            ? Icons.warning_amber_rounded
            : (label == 'UNPAID' ? Icons.schedule_rounded : null));

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? 0.22 : 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (badgeIcon != null) ...[
            Icon(badgeIcon, size: 10, color: color),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              color: color,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }

  void _showDetailPreview({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String amount,
    double? totalAmount,
    double? paidAmount,
    double? remainingAmount,
    String? date,
    DateTime? dueDate,
    String? paymentMode,
    String? note,
    required String status,
    required Color statusColor,
    required IconData icon,
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    String formattedDate = "N/A";
    if (date != null) {
      try {
        formattedDate =
            DateFormat('dd MMM yyyy, hh:mm a').format(DateTime.parse(date));
      } catch (_) {}
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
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
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: statusColor, size: 24),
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
                        const SizedBox(height: 3),
                        Text(subtitle, style: theme.textTheme.bodySmall),
                      ],
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      amount,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: statusColor,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _statusBadge(status, statusColor, isDark),
                  ],
                ),
              ],
            ),
            if (totalAmount != null &&
                paidAmount != null &&
                remainingAmount != null) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.05)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.08)
                        : Colors.grey.shade200,
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _detailMiniStat(
                            'Paid', paidAmount, const Color(0xFF16A34A)),
                        _detailMiniStat(
                            'Remaining', remainingAmount, statusColor),
                      ],
                    ),
                    if (totalAmount > 0) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: (paidAmount / totalAmount).clamp(0.0, 1.0),
                          minHeight: 5,
                          backgroundColor: statusColor.withValues(alpha: 0.14),
                          valueColor:
                              AlwaysStoppedAnimation<Color>(statusColor),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Divider(height: 1),
            const SizedBox(height: 12),
            _detailRow(theme, 'Date', formattedDate),
            if (dueDate != null)
              _detailRow(
                  theme, 'Due Date', DateFormat('dd MMM yyyy').format(dueDate)),
            if (paymentMode != null && paymentMode.isNotEmpty)
              _detailRow(theme, 'Payment Type', paymentMode),
            if (note != null && note.trim().isNotEmpty)
              _detailRow(theme, 'Note', note.trim()),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: onAction,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    actionLabel,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _detailMiniStat(String label, double value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11, color: Colors.grey),
        ),
        const SizedBox(height: 2),
        Text(
          '₹${NumberFormat('#,##,##0.##').format(value)}',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ],
    );
  }

  Widget _detailRow(ThemeData theme, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodySmall),
          const SizedBox(width: 16),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
          ),
        ],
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
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Padding(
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
            Obx(() {
              final type = controller.selectedType.value;
              final statusOptions = type == LedgerType.expense
                  ? [
                      ('all', 'All'),
                      ('income', 'Credit (+)'),
                      ('expense', 'Debit (-)'),
                    ]
                  : [
                      ('all', 'All'),
                      ('unpaid', 'Unpaid'),
                      ('partial', 'Partial'),
                      ('paid', 'Paid'),
                    ];
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    type == LedgerType.expense
                        ? "Transaction Type"
                        : "Payment Status",
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).textTheme.bodySmall?.color),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: statusOptions.map((opt) {
                      final isSelected =
                          controller.statusFilter.value == opt.$1;
                      final theme = Theme.of(context);
                      return ChoiceChip(
                        label: Text(
                          opt.$2,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : (theme.textTheme.bodyMedium?.color ??
                                    Colors.black87),
                            fontWeight: isSelected
                                ? FontWeight.bold
                                : FontWeight.normal,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: AppColors.primary,
                        backgroundColor: theme.cardColor,
                        checkmarkColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                          side: BorderSide(
                            color: isSelected
                                ? AppColors.primary
                                : theme.dividerColor,
                          ),
                        ),
                        onSelected: (sel) {
                          if (sel) controller.statusFilter.value = opt.$1;
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                ],
              );
            }),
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
