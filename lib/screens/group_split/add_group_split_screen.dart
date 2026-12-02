import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spendly/controllers/group_split_controller.dart';
import 'package:spendly/models/group_split_model.dart';
import 'package:spendly/models/myuser.dart';
import 'package:spendly/screens/group_split/widgets/bill_details_card.dart';
import 'package:spendly/screens/group_split/widgets/expense_item_sheet.dart';
import 'package:spendly/screens/group_split/widgets/member_form_card.dart';
import 'package:spendly/screens/group_split/widgets/split_type_selector.dart';
import 'package:spendly/utils/colors.dart';
import 'package:spendly/utils/utils.dart';
import 'package:spendly/widgets/animated_calendar_picker.dart';

class AddGroupSplitScreen extends StatefulWidget {
  const AddGroupSplitScreen({super.key});

  @override
  State<AddGroupSplitScreen> createState() => _AddGroupSplitScreenState();
}

class _AddGroupSplitScreenState extends State<AddGroupSplitScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  DateTime _selectedDate = DateTime.now();
  String _splitType = 'equal'; // 'equal', 'unequal', 'percentage'

  final List<_MemberFormItem> _memberItems = [];

  bool _useDetailedExpenses = false;
  final List<GroupSplitExpense> _expenseItems = [];

  @override
  void initState() {
    super.initState();
    final myUser = MyUser.fromStorage();
    _addMemberItem(
      name: myUser.name.isEmpty ? 'You' : myUser.name,
      phone: myUser.phoneNumber,
      isCreator: true,
    );
    _addMemberItem();
    _amountController.addListener(_onAmountOrMembersChanged);
  }

  void _addMemberItem({
    String name = '',
    String? phone,
    bool isCreator = false,
  }) {
    final nameCtrl = TextEditingController(text: name);
    final phoneCtrl = TextEditingController(text: phone ?? '');
    final valueCtrl = TextEditingController();

    setState(() {
      _memberItems.add(_MemberFormItem(
        nameController: nameCtrl,
        phoneController: phoneCtrl,
        valueController: valueCtrl,
        isCreator: isCreator,
      ));
    });
    _onAmountOrMembersChanged();
  }

  void _removeMemberItem(int index) {
    if (_memberItems[index].isCreator) {
      Utils.showSnackbar(
        'Warning',
        'You cannot remove yourself from the split',
        isError: true,
      );
      return;
    }
    setState(() {
      _memberItems[index].dispose();
      _memberItems.removeAt(index);
    });
    _onAmountOrMembersChanged();
  }

  double _calculateTotalExpense() {
    double total = 0.0;
    for (var exp in _expenseItems) {
      total += exp.amount;
    }
    return total;
  }

  List<Member> _previewMembers() {
    return _memberItems.asMap().entries.map((entry) {
      final idx = entry.key;
      final item = entry.value;
      final name = item.nameController.text.trim().isEmpty
          ? (item.isCreator ? 'You' : 'Member #${idx + 1}')
          : item.nameController.text.trim();
      final phone = item.phoneController.text.trim();
      return Member(
        name: name,
        phone: phone.isEmpty ? null : phone,
        shareAmount: item.calculatedShare,
        paidAmount: 0.0.obs,
        isPaid: false.obs,
      );
    }).toList();
  }

  void _openAddOrEditExpenseSheet({int? editIndex}) {
    final members = _previewMembers();
    final initial = editIndex != null ? _expenseItems[editIndex] : null;
    ExpenseItemBottomSheet.show(
      context: context,
      members: members,
      groupSplitType: _splitType,
      initialExpense: initial,
      onSave: (expense) async {
        setState(() {
          if (editIndex != null) {
            _expenseItems[editIndex] = expense;
          } else {
            _expenseItems.add(expense);
          }
          if (_useDetailedExpenses) {
            _amountController.text =
                _calculateTotalExpense().toStringAsFixed(2);
          }
        });
        _recalculateShares();
      },
    );
  }

  void _removeExpenseItem(int index) {
    setState(() {
      _expenseItems.removeAt(index);
      if (_useDetailedExpenses) {
        _amountController.text = _calculateTotalExpense().toStringAsFixed(2);
      }
    });
    _recalculateShares();
  }

  void _onAmountOrMembersChanged() {
    if (_splitType == 'equal') {
      final double totalAmount = double.tryParse(_amountController.text) ?? 0.0;
      final int count = _memberItems.length;
      if (count > 0 && totalAmount > 0) {
        final share = totalAmount / count;
        for (var item in _memberItems) {
          item.calculatedShare = share;
        }
      } else {
        for (var item in _memberItems) {
          item.calculatedShare = 0.0;
        }
      }
      setState(() {});
    }
  }

  void _recalculateShares() {
    final double totalAmount = double.tryParse(_amountController.text) ?? 0.0;
    if (_splitType == 'equal') {
      _onAmountOrMembersChanged();
    } else if (_splitType == 'percentage') {
      for (var item in _memberItems) {
        final pct = double.tryParse(item.valueController.text) ?? 0.0;
        item.calculatedShare = (pct / 100.0) * totalAmount;
      }
      setState(() {});
    } else if (_splitType == 'unequal') {
      for (var item in _memberItems) {
        final val = double.tryParse(item.valueController.text) ?? 0.0;
        item.calculatedShare = val;
      }
      setState(() {});
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    for (var item in _memberItems) {
      item.dispose();
    }
    super.dispose();
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await AnimatedCalendarPicker.showSingleDate(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2015),
      lastDate: DateTime(2035),
      title: 'Split Date',
      accentColor: AppColors.primary,
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  bool _hasPerExpenseRules() {
    return _expenseItems.any(
      (e) =>
          (e.splitAmong != null && e.splitAmong!.isNotEmpty) ||
          (e.memberShares != null && e.memberShares!.isNotEmpty),
    );
  }

  bool _validateSplits() {
    final double totalAmount = double.tryParse(_amountController.text) ?? 0.0;
    if (_useDetailedExpenses && _expenseItems.isEmpty) {
      Utils.showSnackbar(
        'Error',
        'Please add at least one expense item or turn off Itemized Expenses',
        isError: true,
      );
      return false;
    }
    if (totalAmount <= 0) {
      Utils.showSnackbar(
        'Error',
        'Please enter a valid total amount',
        isError: true,
      );
      return false;
    }

    if (_memberItems.length < 2) {
      Utils.showSnackbar(
        'Error',
        'Please add at least one other member',
        isError: true,
      );
      return false;
    }

    for (int i = 0; i < _memberItems.length; i++) {
      if (_memberItems[i].nameController.text.trim().isEmpty) {
        Utils.showSnackbar(
          'Error',
          'Member #${i + 1} must have a name',
          isError: true,
        );
        return false;
      }
    }

    // When itemized expenses already specify per-expense rules, the backend
    // computes each member's exact share directly from the expenses.
    if (_useDetailedExpenses && _hasPerExpenseRules()) {
      return true;
    }

    if (_splitType == 'unequal') {
      double sum = 0.0;
      for (var item in _memberItems) {
        final val = double.tryParse(item.valueController.text) ?? 0.0;
        if (val <= 0) {
          Utils.showSnackbar(
            'Error',
            'Enter share amount for all members',
            isError: true,
          );
          return false;
        }
        sum += val;
      }
      if ((sum - totalAmount).abs() > 0.05) {
        Utils.showSnackbar(
          'Error',
          'Sum of individual shares (₹${sum.toStringAsFixed(2)}) must equal Total Bill (₹${totalAmount.toStringAsFixed(2)})',
          isError: true,
        );
        return false;
      }
    } else if (_splitType == 'percentage') {
      double sumPct = 0.0;
      for (var item in _memberItems) {
        final pct = double.tryParse(item.valueController.text) ?? 0.0;
        if (pct <= 0) {
          Utils.showSnackbar(
            'Error',
            'Enter percentage for all members',
            isError: true,
          );
          return false;
        }
        sumPct += pct;
      }
      if ((sumPct - 100.0).abs() > 0.05) {
        Utils.showSnackbar(
          'Error',
          'Sum of percentages ($sumPct%) must equal 100%',
          isError: true,
        );
        return false;
      }
    }

    return true;
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    if (!_validateSplits()) return;

    _recalculateShares();

    final hasAnyPayer = _expenseItems.any(
      (e) => e.paidBy != null && e.paidBy!.isNotEmpty,
    );

    final List<Member> membersList = _memberItems.map((item) {
      final double? pct = _splitType == 'percentage'
          ? double.tryParse(item.valueController.text.trim())
          : null;
      return Member(
        name: item.nameController.text.trim(),
        phone: item.phoneController.text.trim().isEmpty
            ? null
            : item.phoneController.text.trim(),
        shareAmount: item.calculatedShare,
        percentage: pct,
        // If itemized expenses track paid_by, backend computes exact paidAmount
        // and net_balance automatically. Otherwise keep creator marked paid.
        paidAmount:
            (!hasAnyPayer && item.isCreator ? item.calculatedShare : 0.0).obs,
        isPaid: (!hasAnyPayer && item.isCreator).obs,
      );
    }).toList();

    final newSplit = GroupSplit(
      id: '',
      userId: '',
      title: _titleController.text.trim(),
      totalAmount: double.parse(_amountController.text),
      splitType: _splitType,
      date: _selectedDate,
      members: RxList<Member>.from(membersList),
      expenses: RxList<GroupSplitExpense>.from(
        _useDetailedExpenses ? _expenseItems : const [],
      ),
      createdAt: DateTime.now(),
    );

    Get.find<GroupSplitController>().addGroupSplit(newSplit);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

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
              'New Group Split',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            Text(
              'Add members & choose split type',
              style: TextStyle(
                fontSize: 11,
                color: isDark ? Colors.white54 : Colors.grey.shade500,
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BillDetailsCard(
                        titleController: _titleController,
                        amountController: _amountController,
                        selectedDate: _selectedDate,
                        onTapDate: () => _selectDate(context),
                        readOnly: _useDetailedExpenses,
                      ),
                      const SizedBox(height: 16),
                      Container(
                        decoration: BoxDecoration(
                          color: theme.cardColor,
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            )
                          ],
                          border: Border.all(
                            color: theme.dividerColor.withOpacity(0.08),
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 10),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color:
                                          AppColors.primary.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Icon(
                                      Icons.list_alt_rounded,
                                      color: AppColors.primary,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Itemized Trip Expenses',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        Text(
                                          'Track who paid, split subset & notes per item',
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: theme.disabledColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Switch.adaptive(
                              value: _useDetailedExpenses,
                              activeColor: AppColors.primary,
                              onChanged: (val) {
                                setState(() {
                                  _useDetailedExpenses = val;
                                  if (val) {
                                    _amountController.text =
                                        _calculateTotalExpense()
                                            .toStringAsFixed(2);
                                  } else {
                                    _amountController.clear();
                                  }
                                });
                                _recalculateShares();
                              },
                            ),
                          ],
                        ),
                      ),
                      if (_useDetailedExpenses) ...[
                        const SizedBox(height: 16),
                        Container(
                          decoration: BoxDecoration(
                            color: theme.cardColor,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: theme.dividerColor.withOpacity(0.08),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.03),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              )
                            ],
                          ),
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  const Text(
                                    'Trip Expenses',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                  TextButton.icon(
                                    onPressed: () =>
                                        _openAddOrEditExpenseSheet(),
                                    icon: const Icon(Icons.add_rounded,
                                        size: 16),
                                    label: const Text('Add Item'),
                                    style: TextButton.styleFrom(
                                      foregroundColor: AppColors.primary,
                                      padding: EdgeInsets.zero,
                                      textStyle: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (_expenseItems.isEmpty) ...[
                                const SizedBox(height: 12),
                                Center(
                                  child: Text(
                                    'No items added yet. Tap "Add Item" to add trip expenses.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: theme.disabledColor,
                                    ),
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ] else ...[
                                const SizedBox(height: 8),
                                ListView.separated(
                                  shrinkWrap: true,
                                  physics:
                                      const NeverScrollableScrollPhysics(),
                                  itemCount: _expenseItems.length,
                                  separatorBuilder: (_, __) => Divider(
                                    height: 12,
                                    color: theme.dividerColor.withOpacity(0.1),
                                  ),
                                  itemBuilder: (context, index) {
                                    final exp = _expenseItems[index];
                                    return Row(
                                      children: [
                                        CircleAvatar(
                                          radius: 18,
                                          backgroundColor: AppColors.primary
                                              .withOpacity(0.1),
                                          child: const Icon(
                                            Icons.receipt_long_rounded,
                                            color: AppColors.primary,
                                            size: 16,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                exp.name,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 14,
                                                ),
                                              ),
                                              const SizedBox(height: 3),
                                              Wrap(
                                                spacing: 6,
                                                runSpacing: 4,
                                                children: [
                                                  if (exp.paidBy != null &&
                                                      exp.paidBy!.isNotEmpty)
                                                    _miniTag(
                                                      'Paid by ${exp.paidBy}',
                                                      Colors.green,
                                                      isDark,
                                                    ),
                                                  _miniTag(
                                                    (exp.splitAmong == null ||
                                                            exp.splitAmong!
                                                                .isEmpty)
                                                        ? 'All members'
                                                        : '${exp.splitAmong!.length} members',
                                                    Colors.blue,
                                                    isDark,
                                                  ),
                                                  if (exp.splitType != null)
                                                    _miniTag(
                                                      exp.splitType!
                                                          .capitalizeFirst!,
                                                      Colors.purple,
                                                      isDark,
                                                    ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                        Text(
                                          '₹${exp.amount.toStringAsFixed(0)}',
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.edit_outlined,
                                            color: AppColors.primary,
                                            size: 18,
                                          ),
                                          onPressed: () =>
                                              _openAddOrEditExpenseSheet(
                                                  editIndex: index),
                                        ),
                                        IconButton(
                                          icon: const Icon(
                                            Icons.delete_outline,
                                            color: Colors.redAccent,
                                            size: 18,
                                          ),
                                          onPressed: () =>
                                              _removeExpenseItem(index),
                                        ),
                                      ],
                                    );
                                  },
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 20),
                      SplitTypeSelector(
                        currentSplitType: _splitType,
                        onSplitTypeChanged: (type) {
                          setState(() {
                            _splitType = type;
                          });
                          _recalculateShares();
                        },
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Padding(
                            padding: const EdgeInsets.only(left: 4),
                            child: Text(
                              'Members & Shares',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: theme.textTheme.titleMedium?.color ??
                                    AppColors.textPrimary,
                              ),
                            ),
                          ),
                          TextButton.icon(
                            onPressed: () => _addMemberItem(),
                            icon: const Icon(
                              Icons.add_circle_outline_rounded,
                              size: 18,
                            ),
                            label: const Text('Add Member'),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              textStyle:
                                  const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _memberItems.length,
                        itemBuilder: (context, index) {
                          final item = _memberItems[index];
                          return MemberFormCard(
                            index: index,
                            nameController: item.nameController,
                            phoneController: item.phoneController,
                            valueController: item.valueController,
                            isCreator: item.isCreator,
                            splitType: _splitType,
                            calculatedShare: item.calculatedShare,
                            onRemove: () => _removeMemberItem(index),
                            onValueChanged: _recalculateShares,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  border: Border(
                    top: BorderSide(
                      color: theme.dividerColor.withOpacity(0.1),
                    ),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.03),
                      blurRadius: 10,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 2,
                        ),
                        child: const Text(
                          'Save Split Group',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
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
      ),
    );
  }

  Widget _miniTag(String text, Color color, bool isDark) {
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

class _MemberFormItem {
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController valueController;
  final bool isCreator;
  double calculatedShare = 0.0;

  _MemberFormItem({
    required this.nameController,
    required this.phoneController,
    required this.valueController,
    required this.isCreator,
  });

  void dispose() {
    nameController.dispose();
    phoneController.dispose();
    valueController.dispose();
  }
}
