import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:spendly/models/group_split_model.dart';
import 'package:spendly/utils/colors.dart';
import 'package:spendly/utils/utils.dart';
import 'package:spendly/widgets/animated_calendar_picker.dart';
import 'package:uuid/uuid.dart';

/// Shared bottom sheet for adding or editing a Group Split expense item.
/// Supports `paid_by`, `split_among`, per-expense `split_type` & `member_shares`,
/// `date`, and `notes` matching the backend `TripExpenseSchema`.
class ExpenseItemBottomSheet extends StatefulWidget {
  final List<Member> members;
  final String groupSplitType;
  final GroupSplitExpense? initialExpense;
  final Future<void> Function(GroupSplitExpense expense) onSave;

  const ExpenseItemBottomSheet({
    super.key,
    required this.members,
    required this.groupSplitType,
    this.initialExpense,
    required this.onSave,
  });

  static Future<void> show({
    required BuildContext context,
    required List<Member> members,
    required String groupSplitType,
    GroupSplitExpense? initialExpense,
    required Future<void> Function(GroupSplitExpense expense) onSave,
  }) {
    return Get.bottomSheet(
      ExpenseItemBottomSheet(
        members: members,
        groupSplitType: groupSplitType,
        initialExpense: initialExpense,
        onSave: onSave,
      ),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
    );
  }

  @override
  State<ExpenseItemBottomSheet> createState() => _ExpenseItemBottomSheetState();
}

class _ExpenseItemBottomSheetState extends State<ExpenseItemBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _notesCtrl;

  late DateTime _selectedDate;
  String? _paidBy;
  String? _paidByPhone;

  /// Null means "Group Default"
  String? _overrideSplitType;
  bool _splitAll = true;
  final Set<String> _selectedMemberKeys = {};
  final Map<String, TextEditingController> _shareCtrls = {};
  bool _isSaving = false;

  bool get _isEditing => widget.initialExpense != null;

  String _memberKey(Member m) => m.name.trim();

  @override
  void initState() {
    super.initState();
    final initial = widget.initialExpense;
    _nameCtrl = TextEditingController(text: initial?.name ?? '');
    _amountCtrl = TextEditingController(
      text: initial != null ? initial.amount.toStringAsFixed(2) : '',
    );
    _notesCtrl = TextEditingController(text: initial?.notes ?? '');
    _selectedDate = initial?.date ?? DateTime.now();
    _paidBy = initial?.paidBy;
    _paidByPhone = initial?.paidByPhone;
    _overrideSplitType = initial?.splitType;

    final shares = initial?.memberShares;
    for (final m in widget.members) {
      final key = _memberKey(m);
      final double? existingShare = shares == null
          ? null
          : (shares[key] ?? (m.phone != null ? shares[m.phone!] : null));
      _shareCtrls[key] = TextEditingController(
        text: existingShare != null ? existingShare.toString() : '',
      );
    }

    if (initial?.splitAmong != null && initial!.splitAmong!.isNotEmpty) {
      _splitAll = false;
      for (final ref in initial.splitAmong!) {
        final match = widget.members.firstWhereOrNull(
          (m) =>
              m.name.trim().toLowerCase() == ref.trim().toLowerCase() ||
              (m.phone != null && m.phone!.trim() == ref.trim()),
        );
        if (match != null) {
          _selectedMemberKeys.add(_memberKey(match));
        }
      }
      if (_selectedMemberKeys.isEmpty) {
        _splitAll = true;
      }
    } else {
      _splitAll = true;
      for (final m in widget.members) {
        _selectedMemberKeys.add(_memberKey(m));
      }
    }

    _amountCtrl.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _amountCtrl.dispose();
    _notesCtrl.dispose();
    for (final c in _shareCtrls.values) {
      c.dispose();
    }
    super.dispose();
  }

  List<Member> get _activeParticipants {
    if (_splitAll) return widget.members;
    return widget.members
        .where((m) => _selectedMemberKeys.contains(_memberKey(m)))
        .toList();
  }

  String get _effectiveSplitType =>
      _overrideSplitType ?? widget.groupSplitType;

  Future<void> _pickDate() async {
    final picked = await AnimatedCalendarPicker.showSingleDate(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2015),
      lastDate: DateTime(2035),
      title: 'Expense Date',
      accentColor: AppColors.primary,
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.parse(_amountCtrl.text.trim());
    final participants = _activeParticipants;
    if (participants.isEmpty) {
      Utils.showSnackbar(
        'Error',
        'Select at least one member to split this expense',
        isError: true,
      );
      return;
    }

    Map<String, double>? memberShares;
    if (_overrideSplitType == 'unequal') {
      memberShares = {};
      double sum = 0.0;
      for (final m in participants) {
        final key = _memberKey(m);
        final val = double.tryParse(_shareCtrls[key]?.text.trim() ?? '') ?? -1;
        if (val < 0) {
          Utils.showSnackbar(
            'Error',
            'Enter a valid share amount for ${m.name}',
            isError: true,
          );
          return;
        }
        memberShares[key] = val;
        sum += val;
      }
      if ((sum - amount).abs() > 0.05) {
        Utils.showSnackbar(
          'Error',
          'Member shares (₹${sum.toStringAsFixed(2)}) must equal ₹${amount.toStringAsFixed(2)}',
          isError: true,
        );
        return;
      }
    } else if (_overrideSplitType == 'percentage') {
      memberShares = {};
      double pctSum = 0.0;
      for (final m in participants) {
        final key = _memberKey(m);
        final pct = double.tryParse(_shareCtrls[key]?.text.trim() ?? '') ?? -1;
        if (pct < 0) {
          Utils.showSnackbar(
            'Error',
            'Enter a valid percentage for ${m.name}',
            isError: true,
          );
          return;
        }
        memberShares[key] = pct;
        pctSum += pct;
      }
      if (pctSum <= 0 || (pctSum - 100.0).abs() > 0.05) {
        Utils.showSnackbar(
          'Error',
          'Percentages (${pctSum.toStringAsFixed(1)}%) must sum to 100%',
          isError: true,
        );
        return;
      }
    }

    final splitAmong = (_splitAll || participants.length == widget.members.length)
        ? <String>[]
        : participants.map(_memberKey).toList();

    final expense = GroupSplitExpense(
      id: widget.initialExpense?.id ?? const Uuid().v4(),
      name: _nameCtrl.text.trim(),
      amount: amount,
      paidBy: _paidBy,
      paidByPhone: _paidByPhone,
      date: _selectedDate,
      splitType: _overrideSplitType,
      splitAmong: splitAmong.isEmpty ? null : splitAmong,
      memberShares: memberShares,
      addedBy: widget.initialExpense?.addedBy,
      notes: _notesCtrl.text.trim().isEmpty ? null : _notesCtrl.text.trim(),
    );

    setState(() => _isSaving = true);
    try {
      await widget.onSave(expense);
      if (mounted && (Get.isBottomSheetOpen ?? false)) {
        Get.back();
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final totalAmount = double.tryParse(_amountCtrl.text.trim()) ?? 0.0;
    final participants = _activeParticipants;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: isDark ? Colors.white24 : Colors.grey.shade300,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _isEditing ? 'Edit Expense Item' : 'Add Expense Item',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Get.back(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(
                  20,
                  4,
                  20,
                  MediaQuery.of(context).viewInsets.bottom + 20,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: InputDecoration(
                          labelText: 'Expense Description',
                          hintText: 'e.g. Hotel, Dinner, Petrol',
                          prefixIcon: const Icon(Icons.receipt_long_rounded),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        validator: (v) => v == null || v.trim().isEmpty
                            ? 'Please enter description'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextFormField(
                              controller: _amountCtrl,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: InputDecoration(
                                labelText: 'Amount (₹)',
                                hintText: '0.00',
                                prefixIcon:
                                    const Icon(Icons.currency_rupee_rounded),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.trim().isEmpty) {
                                  return 'Enter amount';
                                }
                                final parsed = double.tryParse(v.trim());
                                if (parsed == null || parsed <= 0) {
                                  return 'Invalid amount';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: 2,
                            child: InkWell(
                              onTap: _pickDate,
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 15),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: isDark
                                        ? Colors.white24
                                        : Colors.grey.shade400,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.calendar_today_rounded,
                                        size: 16, color: AppColors.primary),
                                    const SizedBox(width: 6),
                                    Expanded(
                                      child: Text(
                                        DateFormat('dd MMM')
                                            .format(_selectedDate),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'Paid By',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Not Specified'),
                            selected: _paidBy == null,
                            selectedColor:
                                AppColors.primary.withOpacity(0.16),
                            onSelected: (_) {
                              setState(() {
                                _paidBy = null;
                                _paidByPhone = null;
                              });
                            },
                          ),
                          ...widget.members.map((m) {
                            final isSelected = _paidBy != null &&
                                _paidBy!.trim().toLowerCase() ==
                                    m.name.trim().toLowerCase();
                            return ChoiceChip(
                              label: Text(m.name),
                              selected: isSelected,
                              selectedColor:
                                  AppColors.primary.withOpacity(0.16),
                              onSelected: (_) {
                                setState(() {
                                  _paidBy = m.name.trim();
                                  _paidByPhone = m.phone?.trim();
                                });
                              },
                            );
                          }),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Split Among',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              setState(() {
                                _splitAll = !_splitAll;
                                if (_splitAll) {
                                  _selectedMemberKeys.clear();
                                  for (final m in widget.members) {
                                    _selectedMemberKeys.add(_memberKey(m));
                                  }
                                }
                              });
                            },
                            child: Text(
                              _splitAll ? 'Custom Select' : 'Select All',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: widget.members.map((m) {
                          final key = _memberKey(m);
                          final isSelected =
                              _splitAll || _selectedMemberKeys.contains(key);
                          return FilterChip(
                            label: Text(m.name),
                            selected: isSelected,
                            selectedColor:
                                AppColors.primary.withOpacity(0.16),
                            checkmarkColor: AppColors.primary,
                            onSelected: (selected) {
                              setState(() {
                                if (_splitAll) {
                                  _splitAll = false;
                                  _selectedMemberKeys.clear();
                                  for (final item in widget.members) {
                                    _selectedMemberKeys.add(_memberKey(item));
                                  }
                                }
                                if (selected) {
                                  _selectedMemberKeys.add(key);
                                } else {
                                  _selectedMemberKeys.remove(key);
                                }
                                if (_selectedMemberKeys.length ==
                                    widget.members.length) {
                                  _splitAll = true;
                                }
                              });
                            },
                          );
                        }).toList(),
                      ),
                      if (participants.isNotEmpty &&
                          _effectiveSplitType == 'equal' &&
                          totalAmount > 0) ...[
                        const SizedBox(height: 8),
                        Text(
                          '₹${(totalAmount / participants.length).toStringAsFixed(2)} per person (${participants.length} ${participants.length == 1 ? 'member' : 'members'})',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      const Text(
                        'Split Method for This Item',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _splitTypeChip(
                              null,
                              'Group (${widget.groupSplitType.capitalizeFirst})'),
                          _splitTypeChip('equal', 'Equal'),
                          _splitTypeChip('unequal', 'Unequal ₹'),
                          _splitTypeChip('percentage', 'Percentage %'),
                        ],
                      ),
                      if (_overrideSplitType == 'unequal' ||
                          _overrideSplitType == 'percentage') ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: isDark
                                ? Colors.white.withOpacity(0.04)
                                : const Color(0xFFF8F9FD),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: isDark
                                  ? Colors.white12
                                  : Colors.grey.shade200,
                            ),
                          ),
                          child: Column(
                            children: participants.map((m) {
                              final key = _memberKey(m);
                              final ctrl = _shareCtrls[key]!;
                              final val = double.tryParse(ctrl.text.trim()) ?? 0;
                              final calcPreview =
                                  _overrideSplitType == 'percentage'
                                      ? (val / 100.0) * totalAmount
                                      : val;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    Expanded(
                                      flex: 3,
                                      child: Text(
                                        m.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 13,
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      flex: 3,
                                      child: TextFormField(
                                        controller: ctrl,
                                        keyboardType: const TextInputType
                                            .numberWithOptions(decimal: true),
                                        onChanged: (_) => setState(() {}),
                                        decoration: InputDecoration(
                                          isDense: true,
                                          hintText:
                                              _overrideSplitType == 'percentage'
                                                  ? '%'
                                                  : '₹',
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                  horizontal: 10, vertical: 8),
                                          border: OutlineInputBorder(
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                        ),
                                      ),
                                    ),
                                    if (_overrideSplitType == 'percentage') ...[
                                      const SizedBox(width: 8),
                                      Text(
                                        '₹${calcPreview.toStringAsFixed(0)}',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _notesCtrl,
                        maxLines: 2,
                        decoration: InputDecoration(
                          labelText: 'Notes (Optional)',
                          hintText: 'Add any memo for this item...',
                          prefixIcon: const Icon(Icons.notes_rounded),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : _handleSave,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          child: _isSaving
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  _isEditing ? 'Update Expense' : 'Add Expense',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _splitTypeChip(String? type, String label) {
    final isSelected = _overrideSplitType == type;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: AppColors.primary.withOpacity(0.16),
      onSelected: (_) => setState(() => _overrideSplitType = type),
    );
  }
}
