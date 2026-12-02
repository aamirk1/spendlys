import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:spendly/controllers/group_split_controller.dart';
import 'package:spendly/models/group_split_model.dart';
import 'package:spendly/screens/group_split/widgets/detail_header_card.dart';
import 'package:spendly/screens/group_split/widgets/detail_stats_card.dart';
import 'package:spendly/screens/group_split/widgets/expense_item_sheet.dart';
import 'package:spendly/screens/group_split/widgets/member_contribution_tile.dart';
import 'package:spendly/services/whatsapp_service.dart';
import 'package:spendly/utils/colors.dart';
import 'package:spendly/utils/utils.dart';
import 'package:spendly/widgets/animated_calendar_picker.dart';
import 'package:spendly/widgets/app_guide_overlay.dart';
import 'package:url_launcher/url_launcher.dart';

class GroupSplitDetailScreen extends StatefulWidget {
  final GroupSplit split;

  const GroupSplitDetailScreen({required this.split, super.key});

  @override
  State<GroupSplitDetailScreen> createState() => _GroupSplitDetailScreenState();
}

class _GroupSplitDetailScreenState extends State<GroupSplitDetailScreen> {
  late final GroupSplitController _controller;
  final GlobalKey _statsKey = GlobalKey();
  final GlobalKey _addExpenseFabKey = GlobalKey();
  final GlobalKey _addMemberKey = GlobalKey();

  GroupSplit get _split => widget.split;

  @override
  void initState() {
    super.initState();
    _controller = Get.find<GroupSplitController>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshFromBackend();
      if (!mounted) return;
      AppGuideTour.showIfFirstTime(
        context: context,
        tourId: 'group_split_detail',
        steps: _buildGuideSteps(),
      );
    });
  }

  @override
  void dispose() {
    AppGuideTour.dismiss();
    super.dispose();
  }

  void _showGuide() {
    AppGuideTour.start(
      context: context,
      tourId: 'group_split_detail',
      steps: _buildGuideSteps(),
    );
  }

  List<GuideStep> _buildGuideSteps() {
    return [
      GuideStep(
        targetKey: _statsKey,
        title: 'Split Progress & Totals',
        description:
            'Shows the total bill amount, how much has been collected, and how much remains across all members.',
        icon: Icons.pie_chart_outline_rounded,
        accentColor: AppColors.primary,
        borderRadius: 20,
      ),
      GuideStep(
        targetKey: _addExpenseFabKey,
        title: 'Add Itemized Expenses',
        description:
            'Tap Add Expense to record an item, select who paid, and split it equally or unequally among selected members.',
        icon: Icons.receipt_long_rounded,
        accentColor: AppColors.primary,
        borderRadius: 28,
      ),
      GuideStep(
        targetKey: _addMemberKey,
        title: 'Add or Manage Members',
        description:
            'Add a new person to this split anytime—balances and settlements update automatically.',
        icon: Icons.person_add_alt_1_rounded,
        accentColor: Colors.deepPurple,
        borderRadius: 12,
      ),
    ];
  }

  Future<void> _refreshFromBackend() async {
    await _controller.fetchGroupSplitById(_split.id);
    if (mounted) setState(() {});
  }

  double _expensePaidByMember(Member member) {
    double total = 0.0;
    final mName = member.name.trim().toLowerCase();
    final mPhone = (member.phone ?? '').replaceAll(RegExp(r'\D'), '');

    for (final exp in _split.expenses) {
      final pName = (exp.paidBy ?? '').trim().toLowerCase();
      final pPhone = (exp.paidByPhone ?? '').replaceAll(RegExp(r'\D'), '');
      final phoneMatch = mPhone.length >= 7 &&
          pPhone.length >= 7 &&
          mPhone.endsWith(pPhone.substring(pPhone.length - 10));
      final nameMatch = pName.isNotEmpty && pName == mName;
      if (phoneMatch || nameMatch) {
        total += exp.amount;
      }
    }
    return total;
  }

  Future<void> _togglePaid(Member member) async {
    final bool currentlyPaid = member.isPaid.value;
    final double expPaid = _expensePaidByMember(member);

    if (currentlyPaid) {
      member.isPaid.value = false;
      member.settledAmount = 0.0;
      member.paidAmount.value = expPaid;
    } else {
      member.isPaid.value = true;
      if (member.paidAmount.value < member.shareAmount) {
        member.paidAmount.value = member.shareAmount;
      }
      member.settledAmount =
          (member.paidAmount.value - expPaid).clamp(0.0, double.infinity);
    }

    await _controller.updateGroupSplit(
      _split,
      partialBody: {
        'members': _split.members.map((m) => m.toMap()).toList(),
      },
      showSuccessToast: false,
    );
    if (mounted) setState(() {});
  }

  void _showRecordPaymentDialog(Member member) {
    final remaining = member.remainingToPay;
    final amtCtrl = TextEditingController(
      text: remaining > 0
          ? remaining.toStringAsFixed(2)
          : member.paidAmount.value.toStringAsFixed(2),
    );
    final formKey = GlobalKey<FormState>();

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Settle for ${member.name}',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Share: ₹${member.shareAmount.toStringAsFixed(2)} • Paid: ₹${member.paidAmount.value.toStringAsFixed(2)}',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: amtCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Total Paid Amount (₹)',
                    prefixIcon: const Icon(Icons.currency_rupee_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (v) {
                    final parsed = double.tryParse(v?.trim() ?? '');
                    if (parsed == null || parsed < 0) {
                      return 'Enter a valid amount';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Get.back(),
                      child: const Text('Cancel',
                          style: TextStyle(color: Colors.grey)),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        final newPaid = double.parse(amtCtrl.text.trim());
                        final expPaid = _expensePaidByMember(member);
                        member.paidAmount.value = newPaid;
                        member.settledAmount =
                            (newPaid - expPaid).clamp(0.0, double.infinity);
                        member.isPaid.value = newPaid >= member.shareAmount - 0.01;
                        Get.back();
                        await _controller.updateGroupSplit(
                          _split,
                          partialBody: {
                            'members':
                                _split.members.map((m) => m.toMap()).toList(),
                          },
                        );
                        if (mounted) setState(() {});
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Save',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openAddExpenseSheet() {
    ExpenseItemBottomSheet.show(
      context: context,
      members: _split.members.toList(),
      groupSplitType: _split.splitType,
      onSave: (expense) async {
        await _controller.addExpenseToSplit(_split, expense);
        if (mounted) setState(() {});
      },
    );
  }

  void _openEditExpenseSheet(GroupSplitExpense expense) {
    if (expense.id == null || expense.id!.isEmpty) {
      Utils.showSnackbar(
        'Error',
        'Cannot edit an expense without an ID. Pull to refresh first.',
        isError: true,
      );
      return;
    }

    ExpenseItemBottomSheet.show(
      context: context,
      members: _split.members.toList(),
      groupSplitType: _split.splitType,
      initialExpense: expense,
      onSave: (updatedExpense) async {
        await _controller.updateExpenseInSplit(
          _split,
          expense.id!,
          updatedExpense,
        );
        if (mounted) setState(() {});
      },
    );
  }

  void _confirmDeleteExpense(GroupSplitExpense expense) {
    if (expense.id == null || expense.id!.isEmpty) return;
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Remove Expense?'),
        content: Text(
          'Remove "${expense.name}" (₹${expense.amount.toStringAsFixed(2)}) and recalculate everyone\'s share?',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () async {
              Get.back();
              await _controller.deleteExpenseFromSplit(_split, expense.id!);
              if (mounted) setState(() {});
            },
            child: const Text('Remove', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showAddMemberDialog() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    Get.dialog(
      Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Add Member',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Member Name',
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Name required' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Phone (Optional)',
                    prefixIcon: const Icon(Icons.phone_outlined),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Get.back(),
                      child: const Text('Cancel',
                          style: TextStyle(color: Colors.grey)),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () async {
                        if (!formKey.currentState!.validate()) return;
                        final newMember = Member(
                          name: nameCtrl.text.trim(),
                          phone: phoneCtrl.text.trim().isEmpty
                              ? null
                              : phoneCtrl.text.trim(),
                          shareAmount: 0.0,
                          paidAmount: 0.0.obs,
                          isPaid: false.obs,
                        );
                        Get.back();
                        await _controller.addMemberToSplit(_split, newMember);
                        if (mounted) setState(() {});
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text(
                        'Add',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showEditSplitDialog() {
    final titleCtrl = TextEditingController(text: _split.title);
    String selectedType = _split.splitType;
    DateTime selectedDate = _split.date;
    final formKey = GlobalKey<FormState>();

    Get.dialog(
      StatefulBuilder(
        builder: (context, setDialogState) {
          return Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Edit Group Split',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: titleCtrl,
                      decoration: InputDecoration(
                        labelText: 'Title',
                        prefixIcon: const Icon(Icons.title_rounded),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Title required'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    InkWell(
                      onTap: () async {
                        final picked =
                            await AnimatedCalendarPicker.showSingleDate(
                          context: context,
                          initialDate: selectedDate,
                          firstDate: DateTime(2015),
                          lastDate: DateTime(2035),
                          title: 'Split Date',
                          accentColor: AppColors.primary,
                        );
                        if (picked != null) {
                          setDialogState(() => selectedDate = picked);
                        }
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade400),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today_rounded,
                                size: 18, color: AppColors.primary),
                            const SizedBox(width: 10),
                            Text(
                              DateFormat('dd MMM yyyy').format(selectedDate),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Default Split Type',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: ['equal', 'unequal', 'percentage'].map((t) {
                        return ChoiceChip(
                          label: Text(t.capitalizeFirst!),
                          selected: selectedType == t,
                          selectedColor: AppColors.primary.withOpacity(0.16),
                          onSelected: (_) =>
                              setDialogState(() => selectedType = t),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Get.back(),
                          child: const Text('Cancel',
                              style: TextStyle(color: Colors.grey)),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () async {
                            if (!formKey.currentState!.validate()) return;
                            Get.back();
                            await _controller.updateGroupSplit(
                              _split,
                              partialBody: {
                                'title': titleCtrl.text.trim(),
                                'date': selectedDate.toIso8601String(),
                                'split_type': selectedType,
                              },
                            );
                            if (mounted) setState(() {});
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Save',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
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
        },
      ),
    );
  }

  void _confirmDelete() {
    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Split Group?'),
        content: const Text(
          'This action will permanently delete this split group and all its contribution details. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
          ),
          TextButton(
            onPressed: () {
              Get.back();
              _controller.deleteGroupSplit(_split.id);
            },
            child: const Text('Delete', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showNotificationOptions(Member member) {
    final String creatorName =
        _split.members.firstWhereOrNull((m) => m.name == 'You')?.name ??
            'the group creator';
    final double dueAmount = member.remainingToPay > 0
        ? member.remainingToPay
        : member.shareAmount;
    final String amount = dueAmount.toStringAsFixed(2);
    final String message =
        "Hey *${member.name}*, your share for *${_split.title}* is *₹$amount*. Please clear your contribution with *$creatorName*. Thank you! - sent via DailyBachat";

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Remind ${member.name}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Choose how you want to send the contribution reminder:',
              style: TextStyle(color: Theme.of(context).disabledColor),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _buildShareBtn(
                    label: 'WhatsApp',
                    icon: CupertinoIcons.phone_fill,
                    color: Colors.green,
                    onTap: () async {
                      Get.back();
                      final phone = member.phone ?? '';
                      if (phone.trim().isEmpty) {
                        Utils.showSnackbar(
                          'Error',
                          'No phone number provided for this member',
                          isError: true,
                        );
                        return;
                      }

                      final formattedDate =
                          DateFormat('yyyy-MM-dd').format(_split.date);

                      final success =
                          await WhatsAppService.sendGroupSplitReminder(
                        phone: phone,
                        recipientName: member.name,
                        amount: dueAmount,
                        title: _split.title,
                        creatorName: creatorName,
                        dueDate: formattedDate,
                      );

                      if (success) {
                        Utils.showSnackbar(
                          'Success',
                          'WhatsApp reminder sent successfully!',
                          isError: false,
                        );
                      } else {
                        final cleanPhone = phone.replaceAll(RegExp(r'\D'), '');
                        final formattedPhone = cleanPhone.length == 10
                            ? '91$cleanPhone'
                            : cleanPhone;

                        final url = Uri.parse(
                          "https://wa.me/$formattedPhone?text=${Uri.encodeComponent(message)}",
                        );

                        if (await canLaunchUrl(url)) {
                          await launchUrl(url,
                              mode: LaunchMode.externalApplication);
                        } else {
                          await Share.share(message);
                        }
                      }
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildShareBtn(
                    label: 'Share App',
                    icon: Icons.share,
                    color: AppColors.primary,
                    onTap: () async {
                      Get.back();
                      await Share.share(message);
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildShareBtn({
    required String label,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  List<_SettlementTransfer> _computeSuggestedSettlements() {
    final debtors = <MapEntry<String, double>>[];
    final creditors = <MapEntry<String, double>>[];

    for (final m in _split.members) {
      final net = m.effectiveNetBalance;
      if (net < -0.5) {
        debtors.add(MapEntry(m.name, -net));
      } else if (net > 0.5) {
        creditors.add(MapEntry(m.name, net));
      }
    }

    final transfers = <_SettlementTransfer>[];
    int i = 0;
    int j = 0;
    while (i < debtors.length && j < creditors.length) {
      final d = debtors[i];
      final c = creditors[j];
      final amt = d.value < c.value ? d.value : c.value;
      if (amt >= 0.5) {
        transfers.add(_SettlementTransfer(from: d.key, to: c.key, amount: amt));
      }
      debtors[i] = MapEntry(d.key, d.value - amt);
      creditors[j] = MapEntry(c.key, c.value - amt);
      if (debtors[i].value < 0.5) i++;
      if (creditors[j].value < 0.5) j++;
    }
    return transfers;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final formattedDate = DateFormat('dd MMMM yyyy').format(_split.date);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.cardColor,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          onPressed: () => Get.back(),
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Split Details',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            Text(
              _split.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                color: isDark ? Colors.white54 : Colors.grey.shade500,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: _showGuide,
            tooltip: 'Screen Guide',
            icon: const Icon(Icons.help_outline_rounded,
                color: AppColors.primary, size: 22),
          ),
          IconButton(
            onPressed: _showEditSplitDialog,
            tooltip: 'Edit Split',
            icon: Icon(
              Icons.edit_rounded,
              color: isDark ? Colors.white70 : Colors.black87,
              size: 20,
            ),
          ),
          IconButton(
            onPressed: _confirmDelete,
            tooltip: 'Delete Split',
            icon: const Icon(Icons.delete_outline_rounded,
                color: Colors.redAccent, size: 21),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: _addExpenseFabKey,
        onPressed: _openAddExpenseSheet,
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_rounded, color: Colors.white),
        label: const Text(
          'Add Expense',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: Obx(() {
          final double collected = _split.collectedAmount;
          final int paidCount =
              _split.members.where((m) => m.isPaid.value).length;
          final double remaining =
              (_split.totalAmount - collected).clamp(0.0, double.infinity);
          final double progress = _split.totalAmount > 0
              ? (collected / _split.totalAmount)
              : 0.0;
          final bool isCompleted =
              _split.totalAmount > 0 && remaining <= 0.05;
          final settlements = _computeSuggestedSettlements();

          return Column(
            children: [
              if (_controller.isMutating.value)
                const LinearProgressIndicator(
                  minHeight: 2.5,
                  color: AppColors.primary,
                ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _refreshFromBackend,
                  color: AppColors.primary,
                  child: AnimationLimiter(
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: AnimationConfiguration.toStaggeredList(
                          duration: const Duration(milliseconds: 340),
                          childAnimationBuilder: (w) => SlideAnimation(
                            verticalOffset: 20,
                            child: FadeInAnimation(child: w),
                          ),
                          children: [
                            DetailHeaderCard(
                              title: _split.title,
                              formattedDate: formattedDate,
                              splitType: _split.splitType,
                              heroTag: 'split_icon_${_split.id}',
                            ),
                            const SizedBox(height: 16),
                            DetailStatsCard(
                              key: _statsKey,
                              totalAmount: _split.totalAmount,
                              collected: collected,
                              remaining: remaining,
                              progress: progress,
                              isCompleted: isCompleted,
                              paidCount: paidCount,
                              totalMembers: _split.members.length,
                            ),
                        if (settlements.isNotEmpty) ...[
                          const SizedBox(height: 20),
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              'Who Owes Whom',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: theme.cardColor,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withOpacity(0.07)
                                    : Colors.grey.shade200,
                              ),
                            ),
                            child: Column(
                              children: settlements.map((t) {
                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 5),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.swap_horiz_rounded,
                                        color: AppColors.primary,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: RichText(
                                          text: TextSpan(
                                            style: TextStyle(
                                              fontSize: 13,
                                              color: isDark
                                                  ? Colors.white
                                                  : Colors.black87,
                                            ),
                                            children: [
                                              TextSpan(
                                                text: t.from,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                              const TextSpan(text: ' pays '),
                                              TextSpan(
                                                text: t.to,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '₹${t.amount.toStringAsFixed(0)}',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 14,
                                          color: Colors.orange.shade700,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(left: 4),
                                child: Text(
                                  'Trip Expenses (${_split.expenses.length})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton.icon(
                              onPressed: _openAddExpenseSheet,
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('Add Expense'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                textStyle: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        if (_split.expenses.isEmpty)
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: theme.cardColor,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withOpacity(0.07)
                                    : Colors.grey.shade200,
                              ),
                            ),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.receipt_long_outlined,
                                  size: 36,
                                  color: theme.disabledColor,
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'No itemized expenses yet',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: theme.disabledColor,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Tap "+ Add Expense" to log individual items & who paid.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: theme.disabledColor,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          Container(
                            decoration: BoxDecoration(
                              color: theme.cardColor,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: isDark
                                    ? Colors.white.withOpacity(0.07)
                                    : Colors.grey.shade200,
                              ),
                            ),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 8),
                            child: ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _split.expenses.length,
                              separatorBuilder: (_, __) => Divider(
                                height: 1,
                                color: theme.dividerColor.withOpacity(0.1),
                              ),
                              itemBuilder: (context, index) {
                                final exp = _split.expenses[index];
                                return _buildExpenseTile(exp, isDark);
                              },
                            ),
                          ),
                        const SizedBox(height: 20),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(left: 4),
                                child: Text(
                                  'Members & Contributions (${_split.members.length})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            TextButton.icon(
                              key: _addMemberKey,
                              onPressed: _showAddMemberDialog,
                              icon: const Icon(Icons.person_add_alt_1_rounded,
                                  size: 18),
                              label: const Text('Add Member'),
                              style: TextButton.styleFrom(
                                foregroundColor: AppColors.primary,
                                textStyle: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ListView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: _split.members.length,
                          itemBuilder: (context, index) {
                            final member = _split.members[index];
                            return MemberContributionTile(
                              member: member,
                              onTogglePaid: () => _togglePaid(member),
                              onRecordPayment: () =>
                                  _showRecordPaymentDialog(member),
                              onNotify: () => _showNotificationOptions(member),
                            );
                          },
                        ),
                      ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  Widget _buildExpenseTile(GroupSplitExpense exp, bool isDark) {
    final expDate = exp.date != null
        ? DateFormat('dd MMM').format(exp.date!)
        : null;
    final splitScope =
        (exp.splitAmong == null || exp.splitAmong!.isEmpty)
            ? 'All members'
            : exp.splitAmong!.join(', ');

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.receipt_long_rounded,
              color: AppColors.primary,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        exp.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14.5,
                        ),
                      ),
                    ),
                    Text(
                      '₹${exp.amount.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    if (exp.paidBy != null && exp.paidBy!.isNotEmpty)
                      _badge(
                        'Paid by ${exp.paidBy}',
                        Colors.green,
                        isDark,
                      ),
                    _badge(
                      'Split: $splitScope',
                      Colors.blue,
                      isDark,
                    ),
                    if (exp.splitType != null && exp.splitType!.isNotEmpty)
                      _badge(
                        exp.splitType!.capitalizeFirst!,
                        Colors.purple,
                        isDark,
                      ),
                    if (expDate != null)
                      _badge(
                        expDate,
                        Colors.grey,
                        isDark,
                      ),
                  ],
                ),
                if (exp.notes != null && exp.notes!.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    exp.notes!,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: isDark ? Colors.white60 : Colors.grey.shade600,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    InkWell(
                      onTap: () => _openEditExpenseSheet(exp),
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(Icons.edit_outlined,
                                size: 14, color: AppColors.primary),
                            SizedBox(width: 4),
                            Text(
                              'Edit',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    InkWell(
                      onTap: () => _confirmDeleteExpense(exp),
                      borderRadius: BorderRadius.circular(8),
                      child: const Padding(
                        padding:
                            EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.delete_outline,
                                size: 14, color: Colors.redAccent),
                            SizedBox(width: 4),
                            Text(
                              'Remove',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: Colors.redAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _badge(String text, Color color, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(isDark ? 0.18 : 0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _SettlementTransfer {
  final String from;
  final String to;
  final double amount;

  const _SettlementTransfer({
    required this.from,
    required this.to,
    required this.amount,
  });
}
