import 'package:flutter/material.dart';
import 'package:flutter_native_contact_picker/model/contact.dart';
import 'package:get/get.dart';
import 'package:spendly/res/routes/routes_name.dart';
import 'package:spendly/utils/utils.dart';
import 'package:spendly/models/myuser.dart';
import 'package:spendly/res/components/custom_button.dart';
import '../../models/loan_modal.dart';
import '../../controllers/loan_controller.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import 'package:spendly/utils/colors.dart';
import 'package:spendly/widgets/animated_calendar_picker.dart';
import 'package:spendly/widgets/entry_date_selector.dart';
import 'package:flutter_native_contact_picker/flutter_native_contact_picker.dart';

class AddLoanScreen extends StatefulWidget {
  final LoanController controller;
  final MyUser myUser;
  final Loan? loan; // Optional loan for edit mode

  const AddLoanScreen({
    required this.myUser,
    super.key,
    required this.controller,
    this.loan,
  });

  @override
  State<AddLoanScreen> createState() => _AddLoanScreenState();
}

class _AddLoanScreenState extends State<AddLoanScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController personController;
  late final TextEditingController phoneController;
  late final TextEditingController amountController;
  late final TextEditingController reasonController;
  late String type;
  String paymentMode = 'Cash';
  DateTime? expectedReturnDate;
  late DateTime date;
  Loan? _selectedExistingLoan;
  double _enteredAmount = 0.0;

  bool get isEditMode => widget.loan != null;

  static const Color themePrimary = Color(0xFF5F33E1);

  final FlutterNativeContactPicker _contactPicker =
      FlutterNativeContactPicker();

  Future<void> _pickContact() async {
    try {
      final Contact? contact = await _contactPicker.selectContact();
      if (contact != null) {
        setState(() {
          personController.text = contact.fullName ?? '';
          if (contact.phoneNumbers != null &&
              contact.phoneNumbers!.isNotEmpty) {
            String rawPhone = contact.phoneNumbers!.first;
            String cleanedPhone = rawPhone.replaceAll(RegExp(r'\D'), '');
            if (cleanedPhone.length > 10) {
              cleanedPhone = cleanedPhone.substring(cleanedPhone.length - 10);
            }
            phoneController.text = cleanedPhone;
          }
        });
      }
    } catch (e, stackTrace) {
      debugPrint("Error picking contact: $e");
      debugPrint(stackTrace.toString());
      Utils.showSnackbar("error".tr,
          "Could not select contact. Please try again or enter details manually.");
    }
  }

  @override
  void initState() {
    super.initState();
    personController =
        TextEditingController(text: widget.loan?.personName ?? "");
    phoneController =
        TextEditingController(text: widget.loan?.personPhone ?? "");
    amountController = TextEditingController(
        text: widget.loan != null ? widget.loan!.amount.toString() : "");
    _enteredAmount = double.tryParse(amountController.text) ?? 0.0;
    reasonController = TextEditingController(text: widget.loan?.reason ?? "");
    type = widget.loan?.type ?? 'borrowed';
    paymentMode = widget.loan?.paymentMode ?? 'Cash';
    expectedReturnDate = widget.loan?.expectedReturnDate;
    date = widget.loan?.date ?? DateTime.now();
  }

  String _normalizePhone(String? raw) {
    if (raw == null) return '';
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 10) return digits.substring(digits.length - 10);
    return digits;
  }

  void _selectExistingLoan(Loan loan) {
    setState(() {
      _selectedExistingLoan = loan;
      personController.text = loan.personName;
      phoneController.text = loan.personPhone ?? '';
      if (loan.paymentMode != null && loan.paymentMode!.isNotEmpty) {
        paymentMode = loan.paymentMode!;
      }
      expectedReturnDate = loan.expectedReturnDate;
    });
  }

  void _clearSelectedExistingLoan({bool clearInputs = true}) {
    setState(() {
      _selectedExistingLoan = null;
      if (clearInputs) {
        personController.clear();
        phoneController.clear();
      }
    });
  }

  Loan? _findExactMatchOpenLoan() {
    final openLoans = widget.controller.getOpenLoansForType(type);
    final enteredPhone = _normalizePhone(phoneController.text);
    final enteredName = personController.text.trim().toLowerCase();

    for (final loan in openLoans) {
      final loanPhone = _normalizePhone(loan.personPhone);
      if (enteredPhone.isNotEmpty &&
          loanPhone.isNotEmpty &&
          enteredPhone == loanPhone) {
        return loan;
      }
      if (enteredName.isNotEmpty &&
          loan.personName.trim().toLowerCase() == enteredName) {
        return loan;
      }
    }
    return null;
  }

  void _showExistingLoanPickerSheet() {
    final openLoans = widget.controller.getOpenLoansForType(type);
    final RxString sheetQuery = ''.obs;

    Get.bottomSheet(
      Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.72,
        ),
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "Select Existing ${type == 'lent' ? 'Lent' : 'Borrowed'} Loan",
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              "Add more amount to an open loan without creating a duplicate entry.",
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 12),
            TextField(
              onChanged: (v) => sheetQuery.value = v.trim().toLowerCase(),
              decoration: InputDecoration(
                hintText: "Search by name or phone",
                prefixIcon: const Icon(Icons.search_rounded, size: 18),
                filled: true,
                fillColor: const Color(0xFFF8F9FD),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: Colors.grey.shade200),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: Obx(() {
                final q = sheetQuery.value;
                final filtered = openLoans.where((loan) {
                  if (q.isEmpty) return true;
                  return loan.personName.toLowerCase().contains(q) ||
                      (loan.personPhone?.toLowerCase().contains(q) ?? false);
                }).toList();

                if (filtered.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Text(
                        "No matching open $type loans found.",
                        style: TextStyle(color: Colors.grey.shade500),
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, idx) {
                    final loan = filtered[idx];
                    final remaining = loan.amount - loan.paidAmount.value;
                    final isSelected = _selectedExistingLoan?.id == loan.id;
                    return ListTile(
                      onTap: () {
                        Get.back();
                        _selectExistingLoan(loan);
                      },
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: isSelected
                              ? themePrimary
                              : Colors.grey.shade200,
                        ),
                      ),
                      tileColor: isSelected
                          ? themePrimary.withOpacity(0.05)
                          : const Color(0xFFF8F9FD),
                      leading: CircleAvatar(
                        backgroundColor: themePrimary.withOpacity(0.12),
                        child: Text(
                          loan.personName.isNotEmpty
                              ? loan.personName[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            color: themePrimary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      title: Text(
                        loan.personName,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      subtitle: Text(
                        "Current: ₹${NumberFormat('#,##,###').format(loan.amount)} • Pending: ₹${NumberFormat('#,##,###').format(remaining)}",
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                      trailing: const Icon(
                        Icons.add_circle_outline_rounded,
                        color: themePrimary,
                      ),
                    );
                  },
                );
              }),
            ),
          ],
          ),
        ),
      ),
      isScrollControlled: true,
    );
  }

  Widget _buildExistingLoanSection() {
    if (_selectedExistingLoan != null) {
      final loan = _selectedExistingLoan!;
      final remaining = loan.amount - loan.paidAmount.value;
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: themePrimary.withOpacity(0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: themePrimary.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            const Icon(Icons.link_rounded, color: themePrimary, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Adding to existing ${loan.type} loan",
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: themePrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    "Current: ₹${NumberFormat('#,##,###').format(loan.amount)} • Pending: ₹${NumberFormat('#,##,###').format(remaining)}",
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: _showExistingLoanPickerSheet,
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                "Change",
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
            IconButton(
              onPressed: () => _clearSelectedExistingLoan(clearInputs: true),
              icon: const Icon(Icons.close_rounded, size: 18),
              color: Colors.grey.shade600,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              tooltip: "Switch to new loan",
            ),
          ],
        ),
      );
    }

    return Obx(() {
      final openLoans = widget.controller.getOpenLoansForType(type);
      if (openLoans.isEmpty) return const SizedBox.shrink();

      final quickList = openLoans.take(5).toList();
      return Container(
        margin: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Add to Existing Open Loan",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade700,
                  ),
                ),
                GestureDetector(
                  onTap: _showExistingLoanPickerSheet,
                  child: Text(
                    "Browse All (${openLoans.length})",
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: themePrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: quickList.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final loan = quickList[idx];
                  return ActionChip(
                    avatar: const Icon(
                      Icons.add_circle_outline_rounded,
                      size: 15,
                      color: themePrimary,
                    ),
                    label: Text(
                      "${loan.personName} • ₹${NumberFormat('#,##,###').format(loan.amount)}",
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    backgroundColor: const Color(0xFFF8F9FD),
                    side: BorderSide(color: themePrimary.withOpacity(0.25)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    onPressed: () => _selectExistingLoan(loan),
                  );
                },
              ),
            ),
          ],
        ),
      );
    });
  }

  @override
  void dispose() {
    personController.dispose();
    phoneController.dispose();
    amountController.dispose();
    reasonController.dispose();
    super.dispose();
  }

  Widget _buildSectionCard({required Widget child}) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.015),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(color: Colors.grey.shade100, width: 1),
      ),
      padding: const EdgeInsets.all(20),
      child: child,
    );
  }

  Widget _buildSleekInputField(
    TextEditingController controller,
    String label,
    String? hint,
    IconData prefixIcon,
    TextInputType keyboardType,
    String? Function(String?)? validator, {
    int maxLines = 1,
    Widget? suffixIcon,
    bool readOnly = false,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      maxLines: maxLines,
      readOnly: readOnly,
      style: TextStyle(
        fontSize: 15,
        color: readOnly ? Colors.grey.shade700 : Colors.black87,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(
          color: Colors.grey.shade500,
          fontSize: 13,
          fontWeight: FontWeight.w500,
        ),
        hintText: hint,
        hintStyle: TextStyle(
          color: Colors.grey.shade400,
          fontSize: 14,
        ),
        prefixIcon: Icon(prefixIcon, color: themePrimary, size: 18),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: const Color(0xFFF8F9FD),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.grey.shade200),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: themePrimary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
        errorStyle: const TextStyle(color: Colors.redAccent, fontSize: 11),
      ),
    );
  }

  Widget buildSleekTypeSelector() {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FD),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  type = 'borrowed';
                  if (_selectedExistingLoan != null &&
                      _selectedExistingLoan!.type != 'borrowed') {
                    _selectedExistingLoan = null;
                    personController.clear();
                    phoneController.clear();
                  }
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: type == 'borrowed'
                      ? AppColors.orange.withOpacity(0.12)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.arrow_downward_rounded,
                      color: type == 'borrowed'
                          ? AppColors.orange
                          : Colors.grey.shade400,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "borrowed_label".tr,
                      style: TextStyle(
                        color: type == 'borrowed'
                            ? AppColors.orange
                            : Colors.grey.shade600,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() {
                  type = 'lent';
                  if (_selectedExistingLoan != null &&
                      _selectedExistingLoan!.type != 'lent') {
                    _selectedExistingLoan = null;
                    personController.clear();
                    phoneController.clear();
                  }
                });
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(vertical: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: type == 'lent'
                      ? AppColors.green.withOpacity(0.12)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.arrow_upward_rounded,
                      color: type == 'lent'
                          ? AppColors.green
                          : Colors.grey.shade400,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      "lent_label".tr,
                      style: TextStyle(
                        color: type == 'lent'
                            ? AppColors.green
                            : Colors.grey.shade600,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget buildPaymentModeSelector() {
    final List<Map<String, dynamic>> paymentModes = [
      {'name': 'Cash', 'icon': Icons.money_rounded},
      {'name': 'UPI', 'icon': Icons.qr_code_scanner_rounded},
      {'name': 'Bank Transfer', 'icon': Icons.account_balance_rounded},
      {'name': 'Credit Card', 'icon': Icons.credit_card_rounded},
      {'name': 'Other', 'icon': Icons.payment_rounded},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Text(
            "Payment Mode",
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade800,
            ),
          ),
        ),
        SizedBox(
          height: 38,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: paymentModes.length,
            itemBuilder: (context, index) {
              final mode = paymentModes[index];
              final isSelected = paymentMode == mode['name'];
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Row(
                    children: [
                      Icon(
                        mode['icon'],
                        color: isSelected ? Colors.white : themePrimary,
                        size: 15,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        mode['name'],
                        style: TextStyle(
                          color:
                              isSelected ? Colors.white : Colors.grey.shade800,
                          fontWeight:
                              isSelected ? FontWeight.bold : FontWeight.w500,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                  selected: isSelected,
                  selectedColor: themePrimary,
                  backgroundColor: const Color(0xFFF8F9FD),
                  shadowColor: Colors.transparent,
                  checkmarkColor: Colors.transparent,
                  showCheckmark: false,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: isSelected ? themePrimary : Colors.grey.shade200,
                    ),
                  ),
                  onSelected: (selected) {
                    if (selected) {
                      setState(() {
                        paymentMode = mode['name'];
                      });
                    }
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget buildDatePickerCard(BuildContext context) {
    final formattedDate = expectedReturnDate != null
        ? DateFormat('dd MMM yyyy').format(expectedReturnDate!)
        : 'select_due_date'.tr;

    DateTime getTargetDate(int days) {
      return DateTime.now().add(Duration(days: days));
    }

    final quickDates = [
      {'label': '1 Wk', 'days': 7},
      {'label': '1 Mo', 'days': 30},
      {'label': '3 Mo', 'days': 90},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 12),
          child: Text(
            "expected_return_date".tr,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: Colors.grey.shade800,
            ),
          ),
        ),
        Row(
          children: [
            Expanded(
              child: Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F9FD),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded,
                        size: 16, color: themePrimary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        formattedDate,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: expectedReturnDate != null
                              ? Colors.black87
                              : Colors.grey.shade400,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              onTap: () => selectCustomDate(context),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: themePrimary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.edit_calendar_rounded,
                    color: themePrimary, size: 18),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: quickDates.map((qd) {
            final targetDate = getTargetDate(qd['days'] as int);
            final isSelected = expectedReturnDate != null &&
                expectedReturnDate!.year == targetDate.year &&
                expectedReturnDate!.month == targetDate.month &&
                expectedReturnDate!.day == targetDate.day;

            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: ChoiceChip(
                label: Text(
                  qd['label'] as String,
                  style: TextStyle(
                    color: isSelected ? Colors.white : Colors.grey.shade800,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                    fontSize: 12,
                  ),
                ),
                selected: isSelected,
                selectedColor: themePrimary,
                backgroundColor: const Color(0xFFF8F9FD),
                shadowColor: Colors.transparent,
                checkmarkColor: Colors.transparent,
                showCheckmark: false,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(
                    color: isSelected ? themePrimary : Colors.grey.shade200,
                  ),
                ),
                onSelected: (selected) {
                  if (selected) {
                    setState(() {
                      expectedReturnDate = targetDate;
                    });
                  }
                },
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Future<void> selectCustomDate(BuildContext context) async {
    final pickedDate = await AnimatedCalendarPicker.showSingleDate(
      context: context,
      initialDate:
          expectedReturnDate ?? DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime(2015),
      lastDate: DateTime(2035),
      title: 'Expected Return Date',
      accentColor: themePrimary,
      showQuickChips: false,
    );
    if (pickedDate != null) {
      setState(() => expectedReturnDate = pickedDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.black87, size: 20),
          onPressed: () => Get.back(),
        ),
        title: Text(
          isEditMode
              ? 'edit_transaction'.tr
              : (_selectedExistingLoan != null
                  ? 'Add to Existing Loan'
                  : 'new_transaction'.tr),
          style: const TextStyle(
              fontWeight: FontWeight.bold, color: Colors.black87, fontSize: 18),
        ),
        centerTitle: false,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Card 1: Amount & Type Selector
                  _buildSectionCard(
                    child: Column(
                      children: [
                        Text(
                          "enter_transaction_amount".tr.toUpperCase(),
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            const Text(
                              "₹",
                              style: TextStyle(
                                fontSize: 36,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(width: 8),
                            IntrinsicWidth(
                              stepWidth: 10,
                              child: TextFormField(
                                controller: amountController,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                onChanged: (val) {
                                  setState(() {
                                    _enteredAmount =
                                        double.tryParse(val) ?? 0.0;
                                  });
                                },
                                style: const TextStyle(
                                  fontSize: 48,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                                cursorColor: themePrimary,
                                decoration: InputDecoration(
                                  hintText: "0",
                                  hintStyle: TextStyle(
                                    fontSize: 48,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey.shade300,
                                  ),
                                  border: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  contentPadding: EdgeInsets.zero,
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) {
                                    return 'amount_required'.tr;
                                  }
                                  final parsed = double.tryParse(value);
                                  if (parsed == null || parsed <= 0) {
                                    return 'invalid_amount'.tr;
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        if (!isEditMode && _selectedExistingLoan != null) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: themePrimary.withOpacity(0.08),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              "Current: ₹${NumberFormat('#,##,###.##').format(_selectedExistingLoan!.amount)}  →  New Total: ₹${NumberFormat('#,##,###.##').format(_selectedExistingLoan!.amount + (_enteredAmount > 0 ? _enteredAmount : 0))}",
                              style: const TextStyle(
                                color: themePrimary,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        buildSleekTypeSelector(),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Card 2: Partner Details
                  _buildSectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: themePrimary.withOpacity(0.08),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.person_pin_rounded,
                                  color: themePrimary, size: 16),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              "Partner Details",
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        if (!isEditMode) _buildExistingLoanSection(),
                        _buildSleekInputField(
                          personController,
                          'contact_name'.tr,
                          'deal_with_hint'.tr,
                          Icons.person_rounded,
                          TextInputType.text,
                          (value) => (value == null || value.isEmpty)
                              ? 'name_required'.tr
                              : null,
                          readOnly: _selectedExistingLoan != null,
                          suffixIcon: _selectedExistingLoan != null
                              ? null
                              : IconButton(
                                  icon: const Icon(Icons.contacts_rounded,
                                      color: themePrimary),
                                  onPressed: _pickContact,
                                ),
                        ),
                        const SizedBox(height: 16),
                        _buildSleekInputField(
                          phoneController,
                          'phone'.tr,
                          'person_phone_hint'.tr,
                          Icons.phone_iphone_rounded,
                          TextInputType.phone,
                          (value) {
                            if (_selectedExistingLoan != null &&
                                (value == null || value.isEmpty)) {
                              return null;
                            }
                            if (value == null || value.isEmpty) {
                              return 'amount_required'.tr;
                            }
                            if (!RegExp(r'^\d{10}$').hasMatch(value)) {
                              return 'Enter a valid 10-digit phone number';
                            }
                            return null;
                          },
                          readOnly: _selectedExistingLoan != null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Card 3: Transaction Details
                  _buildSectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: themePrimary.withOpacity(0.08),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.payment_rounded,
                                  color: themePrimary, size: 16),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              "Transaction Details",
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        buildPaymentModeSelector(),
                        const SizedBox(height: 20),
                        const Divider(height: 1),
                        const SizedBox(height: 20),
                        EntryDateSelector(
                          label: 'Transaction Date',
                          selectedDate: date,
                          accentColor: themePrimary,
                          firstDate: DateTime(2015),
                          lastDate: DateTime.now(),
                          onDateChanged: (d) => setState(() => date = d),
                        ),
                        const SizedBox(height: 20),
                        const Divider(height: 1),
                        const SizedBox(height: 20),
                        buildDatePickerCard(context),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Card 4: Notes / Reason
                  _buildSectionCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                color: themePrimary.withOpacity(0.08),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.description_rounded,
                                  color: themePrimary, size: 16),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              "Note / Memo",
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        _buildSleekInputField(
                          reasonController,
                          'note_memo'.tr,
                          'reason_hint'.tr,
                          Icons.edit_note_rounded,
                          TextInputType.multiline,
                          (value) {
                            if (value != null && value.length > 100) {
                              return 'Note is too long (max 100 chars)';
                            }
                            return null;
                          },
                          maxLines: 2,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // Action Button
                  Obx(() => CustomButton(
                        text: isEditMode
                            ? 'update_record'.tr
                            : (_selectedExistingLoan != null
                                ? 'Add to Existing Loan'
                                : 'save_record'.tr),
                        isLoading: widget.controller.isLoading.value,
                        gradient: const LinearGradient(
                          colors: [
                            themePrimary,
                            Color(0xFF8C66FF),
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        onPressed: () async {
                          if (_formKey.currentState!.validate()) {
                            if (_selectedExistingLoan == null &&
                                expectedReturnDate == null) {
                              Utils.showSnackbar(
                                  "warning".tr, "set_return_date".tr);
                              return;
                            }

                            final enteredAmt =
                                double.parse(amountController.text);

                            if (isEditMode) {
                              final updatedLoan = widget.loan!.copyWith(
                                personName: personController.text,
                                personPhone: phoneController.text,
                                amount: enteredAmt,
                                type: type,
                                paymentMode: paymentMode,
                                reason: reasonController.text,
                                date: date,
                                expectedReturnDate: expectedReturnDate,
                              );
                              await widget.controller.updateLoan(updatedLoan);
                            } else if (_selectedExistingLoan != null) {
                              await widget.controller.addMoreToLoan(
                                loanId: _selectedExistingLoan!.id,
                                additionalAmount: enteredAmt,
                                paymentMode: paymentMode,
                                reason: reasonController.text,
                                date: date,
                                expectedReturnDate: expectedReturnDate,
                                navigateAfterSave: true,
                              );
                            } else {
                              final matchingLoan = _findExactMatchOpenLoan();
                              if (matchingLoan != null) {
                                final shouldMerge = await Get.dialog<bool>(
                                  AlertDialog(
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(20)),
                                    title: const Text(
                                      "Existing Open Loan Found",
                                      style: TextStyle(
                                          fontWeight: FontWeight.bold),
                                    ),
                                    content: Text(
                                      "You already have an open $type loan with ${matchingLoan.personName} (Current: ₹${NumberFormat('#,##,###.##').format(matchingLoan.amount)}).\n\nAdd ₹${NumberFormat('#,##,###.##').format(enteredAmt)} to this existing loan (New Total: ₹${NumberFormat('#,##,###.##').format(matchingLoan.amount + enteredAmt)})?",
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Get.back(result: false),
                                        child: const Text("Create Separate"),
                                      ),
                                      ElevatedButton(
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: themePrimary,
                                          foregroundColor: Colors.white,
                                        ),
                                        onPressed: () => Get.back(result: true),
                                        child: const Text("Add to Existing"),
                                      ),
                                    ],
                                  ),
                                );
                                if (shouldMerge == null) return;
                                if (shouldMerge) {
                                  await widget.controller.addMoreToLoan(
                                    loanId: matchingLoan.id,
                                    additionalAmount: enteredAmt,
                                    paymentMode: paymentMode,
                                    reason: reasonController.text,
                                    date: date,
                                    expectedReturnDate: expectedReturnDate,
                                    navigateAfterSave: true,
                                  );
                                  return;
                                }
                              }

                              final loan = Loan(
                                userId: widget.myUser.userId,
                                id: const Uuid().v4(),
                                personName: personController.text,
                                personPhone: phoneController.text,
                                amount: enteredAmt,
                                paidAmount: 0.0.obs,
                                expectedReturnDate: expectedReturnDate!,
                                reason: reasonController.text,
                                type: type,
                                paymentMode: paymentMode,
                                date: date,
                                status: 'pending'.obs,
                              );
                              await widget.controller.addLoan(loan);
                            }
                          }
                        },
                        borderRadius: 14,
                      )),
                  const SizedBox(height: 32),

                  // Recent Entries Section
                  buildRecentEntries(),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget buildRecentEntries() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'recent_transactions'.tr,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            Obx(() => widget.controller.loans.length > 5
                ? GestureDetector(
                    onTap: () =>
                        Get.offNamed(RoutesName.addLendBorrowView, arguments: {
                      'myUser': widget.myUser,
                      'index': type == 'lent' ? 0 : 1,
                    }),
                    child: const Text(
                      'view_all',
                      style: TextStyle(
                        fontSize: 12,
                        color: themePrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  )
                : const SizedBox.shrink()),
          ],
        ),
        const SizedBox(height: 14),
        Obx(() {
          final recentLoans = widget.controller.loans.take(5).toList();

          if (recentLoans.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(
                  children: [
                    Icon(Icons.receipt_long_rounded,
                        size: 44, color: Colors.grey.shade300),
                    const SizedBox(height: 12),
                    Text(
                      "no_loan_records".tr,
                      style:
                          TextStyle(color: Colors.grey.shade400, fontSize: 13),
                    ),
                  ],
                ),
              ),
            );
          }

          return Column(
            children: recentLoans.map((loan) {
              final isLent = loan.type == 'lent';
              final color = isLent ? AppColors.green : AppColors.orange;
              final icon = isLent ? Icons.arrow_upward : Icons.arrow_downward;

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade100),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.01),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    )
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, color: color, size: 16),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            loan.personName,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              Text(
                                DateFormat('dd MMM yyyy').format(loan.date),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: color.withOpacity(0.08),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  isLent ? "Lent" : "Borrowed",
                                  style: TextStyle(
                                    fontSize: 8,
                                    fontWeight: FontWeight.bold,
                                    color: color,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          "₹${loan.amount.toStringAsFixed(0)}",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: color,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          loan.paymentMode ?? 'N/A',
                          style: TextStyle(
                            fontSize: 9,
                            color: Colors.grey.shade400,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }).toList(),
          );
        }),
      ],
    );
  }
}

extension LoanExtension on Loan {
  Loan copyWith({
    String? personName,
    String? personPhone,
    double? amount,
    String? type,
    String? paymentMode,
    String? reason,
    DateTime? date,
    DateTime? expectedReturnDate,
  }) {
    return Loan(
      id: id,
      userId: userId,
      personName: personName ?? this.personName,
      personPhone: personPhone ?? this.personPhone,
      amount: amount ?? this.amount,
      paidAmount: paidAmount,
      status: status,
      date: date ?? this.date,
      expectedReturnDate: expectedReturnDate ?? this.expectedReturnDate,
      type: type ?? this.type,
      paymentMode: paymentMode ?? this.paymentMode,
      reason: reason ?? this.reason,
      paymentHistory: paymentHistory,
    );
  }
}
