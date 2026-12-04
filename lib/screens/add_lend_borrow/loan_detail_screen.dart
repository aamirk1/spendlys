import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:percent_indicator/circular_percent_indicator.dart';
import 'package:spendly/controllers/loan_controller.dart';
import 'package:spendly/models/loan_modal.dart';
import 'package:spendly/models/myuser.dart';
import 'package:spendly/res/components/custom_button.dart';
import 'package:spendly/screens/add_lend_borrow/widgets/loan_details_screen_widgets/payment_history_card.dart';
import 'package:spendly/screens/home/widgets/pressable_scale.dart';
import 'package:spendly/utils/colors.dart';
import 'package:spendly/utils/utils.dart';
import 'package:spendly/widgets/animated_calendar_picker.dart';
import 'add_loan_screen.dart';

class LoanDetailScreen extends StatefulWidget {
  final Loan loan;
  final LoanController controller;

  const LoanDetailScreen(
      {required this.loan, required this.controller, super.key});

  @override
  State<LoanDetailScreen> createState() => _LoanDetailScreenState();
}

class _LoanDetailScreenState extends State<LoanDetailScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entryController;
  late final Animation<double> _fadeAnim;
  late final Animation<Offset> _slideAnim;

  Loan get _currentLoan =>
      widget.controller.loans.firstWhereOrNull((l) => l.id == widget.loan.id) ??
      widget.loan;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _fadeAnim = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutCubic,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutCubic,
    ));
    _entryController.forward();
  }

  @override
  void dispose() {
    _entryController.dispose();
    super.dispose();
  }

  _LoanStatusInfo _resolveStatus(Loan loan) {
    final raw = loan.status.value.toLowerCase().trim();
    final double total = loan.amount;
    final double paid = loan.paidAmount.value;
    final bool isPaid = raw == 'paid' || (total > 0 && paid >= total);

    if (isPaid) {
      return const _LoanStatusInfo(
        label: 'PAID',
        color: Color(0xFF16A34A),
        icon: Icons.check_circle_rounded,
      );
    }

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final bool isOverdue = loan.expectedReturnDate != null &&
        DateTime(
          loan.expectedReturnDate!.year,
          loan.expectedReturnDate!.month,
          loan.expectedReturnDate!.day,
        ).isBefore(today);

    if (isOverdue) {
      return const _LoanStatusInfo(
        label: 'OVERDUE',
        color: Color(0xFFDC2626),
        icon: Icons.warning_amber_rounded,
      );
    }
    if (paid > 0 || raw.contains('partial')) {
      return const _LoanStatusInfo(
        label: 'PARTIAL',
        color: Color(0xFFD97706),
        icon: Icons.timelapse_rounded,
      );
    }
    return const _LoanStatusInfo(
      label: 'UNPAID',
      color: Color(0xFFDC2626),
      icon: Icons.schedule_rounded,
    );
  }

  String _dueCountdownText(Loan loan, bool isPaid) {
    if (isPaid) return 'Settled';
    if (loan.expectedReturnDate == null) return 'No due date';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = DateTime(
      loan.expectedReturnDate!.year,
      loan.expectedReturnDate!.month,
      loan.expectedReturnDate!.day,
    );
    final diff = due.difference(today).inDays;
    if (diff < 0) {
      final d = diff.abs();
      return 'Overdue by $d ${d == 1 ? 'day' : 'days'}';
    }
    if (diff == 0) return 'Due today';
    return 'Due in $diff ${diff == 1 ? 'day' : 'days'}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: theme.textTheme.titleLarge?.color,
          ),
          onPressed: () => Get.back(),
        ),
        title: Text(
          "loan_details".tr,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: theme.textTheme.titleLarge?.color,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Edit Loan',
            icon: const Icon(Icons.edit_outlined, color: AppColors.primary),
            onPressed: () {
              final loan = _currentLoan;
              Get.to(() => AddLoanScreen(
                    myUser: MyUser(
                      userId: loan.userId,
                      name: '',
                      email: '',
                      phoneNumber: '',
                      lastLogin: Timestamp.fromDate(loan.date),
                    ),
                    controller: widget.controller,
                    loan: loan,
                  ));
            },
          ),
          IconButton(
            tooltip: 'Delete Loan',
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent),
            onPressed: () => _showDeleteDialog(context),
          ),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () => widget.controller.fetchLoans(forceRefresh: true),
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 36),
            child: FadeTransition(
              opacity: _fadeAnim,
              child: SlideTransition(
                position: _slideAnim,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Obx(() => _buildBankingHeroCard(context, _currentLoan, isDark)),
                    const SizedBox(height: 16),
                    Obx(() => _buildLoanMetadataCard(context, _currentLoan, isDark)),
                    const SizedBox(height: 22),
                    _buildQuickActionsHeader(context),
                    const SizedBox(height: 12),
                    _buildQuickActionGrid(context),
                    const SizedBox(height: 26),
                    Obx(() => PaymentHistoryCard(loan: _currentLoan)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBankingHeroCard(BuildContext context, Loan loan, bool isDark) {
    final bool isLent = loan.type.toLowerCase() == 'lent';
    final _LoanStatusInfo statusInfo = _resolveStatus(loan);
    final bool isPaid = statusInfo.label == 'PAID';
    final double total = loan.amount;
    final double paid = loan.paidAmount.value;
    final double remaining = (total - paid).clamp(0.0, double.infinity);
    final double ratio = total > 0 ? (paid / total).clamp(0.0, 1.0) : 0.0;

    final List<Color> gradientColors = isLent
        ? const [Color(0xFF065F46), Color(0xFF0F766E)]
        : const [Color(0xFF311068), Color(0xFF5F33E1)];

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: gradientColors.last.withValues(alpha: isDark ? 0.28 : 0.3),
            blurRadius: 22,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            Positioned(
              right: -32,
              top: -32,
              child: Container(
                width: 130,
                height: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            Positioned(
              left: -24,
              bottom: -44,
              child: Container(
                width: 110,
                height: 110,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.05),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: Colors.white.withValues(alpha: 0.18),
                        child: Text(
                          loan.personName.isNotEmpty
                              ? loan.personName[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              loan.personName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Icon(
                                  isLent
                                      ? Icons.call_made_rounded
                                      : Icons.call_received_rounded,
                                  size: 13,
                                  color: Colors.white70,
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    isLent
                                        ? "lent_to".tr
                                        : "borrowed_from".tr,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white70,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: Container(
                          key: ValueKey(statusInfo.label),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(statusInfo.icon,
                                  size: 13, color: statusInfo.color),
                              const SizedBox(width: 4),
                              Text(
                                statusInfo.label,
                                style: TextStyle(
                                  color: statusInfo.color,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isPaid
                                  ? 'TOTAL SETTLED'
                                  : "remaining_label".tr.toUpperCase(),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 4),
                            TweenAnimationBuilder<double>(
                              tween: Tween<double>(
                                begin: 0,
                                end: isPaid ? total : remaining,
                              ),
                              duration: const Duration(milliseconds: 480),
                              curve: Curves.easeOutCubic,
                              builder: (_, val, __) => Text(
                                '₹${NumberFormat('#,##,##0.##').format(val)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 30,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: -0.5,
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              _dueCountdownText(loan, isPaid),
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TweenAnimationBuilder<double>(
                        tween: Tween<double>(begin: 0, end: ratio),
                        duration: const Duration(milliseconds: 520),
                        curve: Curves.easeOutCubic,
                        builder: (_, val, __) => CircularPercentIndicator(
                          radius: 36.0,
                          lineWidth: 6.5,
                          percent: val.clamp(0.0, 1.0),
                          animation: false,
                          circularStrokeCap: CircularStrokeCap.round,
                          backgroundColor: Colors.white.withValues(alpha: 0.18),
                          progressColor: Colors.white,
                          center: Text(
                            "${(val.clamp(0.0, 1.0) * 100).round()}%",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        _heroMetric("total_loan".tr, total),
                        Container(
                          width: 1,
                          height: 28,
                          color: Colors.white24,
                          margin: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        _heroMetric("paid_label".tr, paid),
                        Container(
                          width: 1,
                          height: 28,
                          color: Colors.white24,
                          margin: const EdgeInsets.symmetric(horizontal: 12),
                        ),
                        _heroMetric("remaining_label".tr, remaining),
                      ],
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

  Widget _heroMetric(String label, double value) {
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
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 3),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: value),
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            builder: (_, val, __) => Text(
              '₹${NumberFormat('#,##,##0').format(val)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoanMetadataCard(BuildContext context, Loan loan, bool isDark) {
    final theme = Theme.of(context);
    final String startDateStr = DateFormat('dd MMM yyyy').format(loan.date);
    final String dueDateStr = loan.expectedReturnDate != null
        ? DateFormat('dd MMM yyyy').format(loan.expectedReturnDate!)
        : "na".tr;
    final String modeStr =
        (loan.paymentMode != null && loan.paymentMode!.isNotEmpty)
            ? loan.paymentMode!
            : 'Cash';
    final String? phoneStr =
        (loan.personPhone != null && loan.personPhone!.trim().isNotEmpty)
            ? loan.personPhone!.trim()
            : null;
    final String? noteStr =
        (loan.reason != null && loan.reason!.trim().isNotEmpty)
            ? loan.reason!.trim()
            : null;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color:
              isDark ? Colors.white.withValues(alpha: 0.06) : Colors.grey.shade100,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.14 : 0.03),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _metaTile(
                context,
                Icons.event_available_rounded,
                'Start Date',
                startDateStr,
                AppColors.primary,
              ),
              const SizedBox(width: 10),
              _metaTile(
                context,
                Icons.calendar_today_rounded,
                "due_date".tr,
                dueDateStr,
                AppColors.warning,
              ),
              const SizedBox(width: 10),
              _metaTile(
                context,
                Icons.account_balance_wallet_rounded,
                'Mode',
                modeStr,
                const Color(0xFF0F766E),
              ),
            ],
          ),
          if (phoneStr != null || noteStr != null) ...[
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(height: 1),
            ),
            if (phoneStr != null)
              Row(
                children: [
                  Icon(Icons.phone_iphone_rounded,
                      size: 15, color: Colors.grey.shade500),
                  const SizedBox(width: 8),
                  Text(
                    phoneStr,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: theme.textTheme.bodyMedium?.color,
                    ),
                  ),
                ],
              ),
            if (phoneStr != null && noteStr != null) const SizedBox(height: 8),
            if (noteStr != null)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.notes_rounded,
                      size: 15, color: Colors.grey.shade500),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      noteStr,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: theme.textTheme.bodySmall?.color,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ],
      ),
    );
  }

  Widget _metaTile(
    BuildContext context,
    IconData icon,
    String label,
    String value,
    Color color,
  ) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.04)
              : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 13, color: color),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                      color: theme.textTheme.bodySmall?.color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: theme.textTheme.bodyLarge?.color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActionsHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          "quick_actions".tr,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Theme.of(context).textTheme.titleLarge?.color,
          ),
        ),
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.bolt_rounded,
              color: AppColors.primary, size: 18),
        ),
      ],
    );
  }

  Widget _buildQuickActionGrid(BuildContext context) {
    return Obx(() {
      final loan = _currentLoan;
      final isPaid = _resolveStatus(loan).label == 'PAID';

      if (isPaid) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF16A34A).withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFF16A34A).withValues(alpha: 0.25),
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.verified_rounded,
                  color: Color(0xFF16A34A), size: 22),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  "loan_fully_paid_msg".tr,
                  style: const TextStyle(
                    color: Color(0xFF16A34A),
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ),
            ],
          ),
        );
      }

      return Row(
        children: [
          _betterActionButton(
            context,
            "record_payment".tr,
            Icons.payments_outlined,
            AppColors.primary,
            () => _showPaymentSheet(context),
          ),
          const SizedBox(width: 10),
          _betterActionButton(
            context,
            "pay_full".tr,
            Icons.verified_outlined,
            const Color(0xFF16A34A),
            () => _markAsFullyPaid(context),
          ),
          const SizedBox(width: 10),
          _betterActionButton(
            context,
            "Add More",
            Icons.add_card_rounded,
            const Color(0xFFD97706),
            () => _showAddMoreSheet(context),
          ),
        ],
      );
    });
  }

  Widget _betterActionButton(
    BuildContext context,
    String label,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: PressableScale(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
          decoration: BoxDecoration(
            color: Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: color.withValues(alpha: isDark ? 0.35 : 0.22),
              width: 1.3,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: isDark ? 0.12 : 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 22),
              ),
              const SizedBox(height: 9),
              Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddMoreSheet(BuildContext context) {
    final loan = _currentLoan;
    final amountController = TextEditingController();
    final noteController = TextEditingController();
    final RxString selectedMode = (loan.paymentMode ?? 'Cash').obs;
    final Rxn<DateTime> selectedDueDate =
        Rxn<DateTime>(loan.expectedReturnDate);
    final RxDouble enteredAmount = 0.0.obs;

    final paymentModes = [
      'Cash',
      'UPI',
      'Bank Transfer',
      'Credit Card',
      'Other'
    ];

    Get.bottomSheet(
      Container(
        padding: EdgeInsets.fromLTRB(
            24, 14, 24, MediaQuery.of(context).viewInsets.bottom + 20),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).dividerColor.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                "Add More Amount",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: Theme.of(context).textTheme.titleLarge?.color,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                "Add to ${loan.personName}'s ${loan.type == 'lent' ? 'lent' : 'borrowed'} loan (Current: ₹${NumberFormat('#,##,###').format(loan.amount)})",
                style: TextStyle(
                  color: Theme.of(context).textTheme.bodySmall?.color,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 18),
              TextField(
                controller: amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                autofocus: true,
                onChanged: (val) =>
                    enteredAmount.value = double.tryParse(val) ?? 0.0,
                style:
                    const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
                decoration: InputDecoration(
                  prefixIcon: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Icon(Icons.currency_rupee, size: 28),
                  ),
                  hintText: "0.00",
                  filled: true,
                  fillColor:
                      Theme.of(context).dividerColor.withValues(alpha: 0.05),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(18),
                    borderSide:
                        const BorderSide(color: AppColors.primary, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Obx(() {
                final newTotal = loan.amount +
                    (enteredAmount.value > 0 ? enteredAmount.value : 0.0);
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD97706).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "New Total Loan",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFB45309),
                        ),
                      ),
                      Text(
                        "₹${NumberFormat('#,##,###.##').format(newTotal)}",
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFFB45309),
                        ),
                      ),
                    ],
                  ),
                );
              }),
              const SizedBox(height: 16),
              Text(
                "Payment Mode",
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).textTheme.bodySmall?.color,
                ),
              ),
              const SizedBox(height: 8),
              Obx(() => Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: paymentModes.map((mode) {
                      final isSelected = selectedMode.value == mode;
                      return ChoiceChip(
                        label: Text(
                          mode,
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : Theme.of(context).textTheme.bodyMedium?.color,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: AppColors.primary,
                        showCheckmark: false,
                        onSelected: (sel) {
                          if (sel) selectedMode.value = mode;
                        },
                      );
                    }).toList(),
                  )),
              const SizedBox(height: 14),
              TextField(
                controller: noteController,
                maxLength: 100,
                decoration: InputDecoration(
                  labelText: "Note / Reason (optional)",
                  prefixIcon: const Icon(Icons.edit_note_rounded),
                  filled: true,
                  fillColor:
                      Theme.of(context).dividerColor.withValues(alpha: 0.05),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Obx(() => InkWell(
                    onTap: () async {
                      final picked = await AnimatedCalendarPicker.showSingleDate(
                        context: context,
                        initialDate: selectedDueDate.value ??
                            DateTime.now().add(const Duration(days: 30)),
                        firstDate: DateTime(2015),
                        lastDate: DateTime(2035),
                        title: 'Expected Return Date',
                        accentColor: AppColors.primary,
                        showQuickChips: false,
                      );
                      if (picked != null) {
                        selectedDueDate.value = picked;
                      }
                    },
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: Theme.of(context)
                            .dividerColor
                            .withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today_rounded,
                              size: 16, color: AppColors.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              selectedDueDate.value != null
                                  ? "Due: ${DateFormat('dd MMM yyyy').format(selectedDueDate.value!)}"
                                  : "Set Due Date (optional)",
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.w600),
                            ),
                          ),
                          const Text(
                            "Change",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )),
              const SizedBox(height: 22),
              Obx(() => CustomButton(
                    text: "ADD TO LOAN",
                    height: 54,
                    borderRadius: 18,
                    isLoading: widget.controller.isLoading.value,
                    onPressed: () async {
                      final amt = double.tryParse(amountController.text);
                      if (amt == null || amt <= 0) {
                        Utils.showSnackbar("error".tr, "enter_amount_hint".tr);
                        return;
                      }
                      final success = await widget.controller.addMoreToLoan(
                        loanId: loan.id,
                        additionalAmount: amt,
                        paymentMode: selectedMode.value,
                        reason: noteController.text,
                        date: DateTime.now(),
                        expectedReturnDate: selectedDueDate.value,
                      );
                      if (success) {
                        Get.back();
                      }
                    },
                  )),
              const SizedBox(height: 6),
            ],
            ),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  void _showPaymentSheet(BuildContext context) {
    final loan = _currentLoan;
    final remaining = (loan.amount - loan.paidAmount.value).clamp(0.0, loan.amount);
    final amountController = TextEditingController();
    Get.bottomSheet(
      Container(
        padding: EdgeInsets.fromLTRB(
            24, 14, 24, MediaQuery.of(context).viewInsets.bottom + 20),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.2),
              blurRadius: 20,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).dividerColor.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 22),
            Text(
              "record_payment".tr,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w900,
                color: Theme.of(context).textTheme.titleLarge?.color,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "${"how_much_paid".tr} (Due: ₹${NumberFormat('#,##,###.##').format(remaining)})",
              style: TextStyle(
                color: Theme.of(context).textTheme.bodySmall?.color,
                fontSize: 13.5,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              controller: amountController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              autofocus: true,
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
              decoration: InputDecoration(
                prefixIcon: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(Icons.currency_rupee, size: 28),
                ),
                hintText: "0.00",
                filled: true,
                fillColor:
                    Theme.of(context).dividerColor.withValues(alpha: 0.05),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(20),
                  borderSide:
                      const BorderSide(color: AppColors.primary, width: 2),
                ),
              ),
            ),
            if (remaining > 0) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  if (remaining >= 2)
                    ActionChip(
                      label: Text(
                        "50% (₹${NumberFormat('#,##,###').format(remaining / 2)})",
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      onPressed: () => amountController.text =
                          (remaining / 2).toStringAsFixed(0),
                    ),
                  ActionChip(
                    label: Text(
                      "Full (₹${NumberFormat('#,##,###').format(remaining)})",
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                    onPressed: () =>
                        amountController.text = remaining.toStringAsFixed(0),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 24),
            CustomButton(
              text: "record_payment".tr.toUpperCase(),
              height: 54,
              borderRadius: 18,
              onPressed: () async {
                final amt = double.tryParse(amountController.text);
                if (amt != null && amt > 0) {
                  await widget.controller.updatePayment(loan.id, amt);
                  if (Get.isBottomSheetOpen ?? false) Get.back();
                  Utils.showSnackbar("success".tr, "payment_recorded_msg".tr);
                } else {
                  Utils.showSnackbar("error".tr, "enter_amount_hint".tr);
                }
              },
            ),
            const SizedBox(height: 6),
          ],
            ),
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  void _markAsFullyPaid(BuildContext context) {
    final loan = _currentLoan;
    final remaining = loan.amount - loan.paidAmount.value;
    if (remaining <= 0) {
      Utils.showSnackbar("info".tr, "loan_fully_paid_msg".tr);
      return;
    }

    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          "clear_full_balance".tr,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text(
          "${"clear_balance_desc".tr} ₹${NumberFormat('#,###').format(remaining)}.",
          style: const TextStyle(fontSize: 15),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              "cancel_btn".tr,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          CustomButton(
            onPressed: () async {
              await widget.controller.updatePayment(loan.id, remaining);
              Get.back();
              Utils.showSnackbar("success".tr, "loan_fully_paid_msg".tr);
            },
            backgroundColor: AppColors.success,
            text: "confirm_btn".tr,
            width: 140,
            height: 46,
          ),
        ],
      ),
    );
  }

  void _showDeleteDialog(BuildContext context) {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          "delete_record_title".tr,
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        content: Text("delete_record_desc".tr),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: Text(
              "cancel_btn".tr,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          CustomButton(
            onPressed: () async {
              await widget.controller.deleteLoan(_currentLoan.id);
            },
            backgroundColor: Colors.redAccent,
            text: "delete_btn".tr,
            width: 140,
            height: 46,
          ),
        ],
      ),
    );
  }
}

class _LoanStatusInfo {
  final String label;
  final Color color;
  final IconData icon;

  const _LoanStatusInfo({
    required this.label,
    required this.color,
    required this.icon,
  });
}
