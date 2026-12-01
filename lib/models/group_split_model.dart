import 'package:get/get.dart';

class Member {
  String? userId;
  String name;
  String? phone;
  double shareAmount;
  RxDouble paidAmount;
  double settledAmount;
  double? percentage;
  RxBool isPaid;
  double? netBalance;

  Member({
    this.userId,
    required this.name,
    this.phone,
    required this.shareAmount,
    required RxDouble paidAmount,
    this.settledAmount = 0.0,
    this.percentage,
    required RxBool isPaid,
    this.netBalance,
  })  : paidAmount = paidAmount,
        isPaid = isPaid;

  double get effectiveNetBalance =>
      netBalance ?? (paidAmount.value - shareAmount);

  double get remainingToPay =>
      (shareAmount - paidAmount.value).clamp(0.0, double.infinity);

  Map<String, dynamic> toMap() {
    return {
      if (userId != null && userId!.isNotEmpty) 'user_id': userId,
      'name': name,
      if (phone != null && phone!.isNotEmpty) 'phone': phone,
      'share_amount': shareAmount,
      'paid_amount': paidAmount.value,
      'settled_amount': settledAmount,
      if (percentage != null) 'percentage': percentage,
      'is_paid': isPaid.value,
      if (netBalance != null) 'net_balance': netBalance,
    };
  }

  factory Member.fromMap(Map<String, dynamic> map) {
    return Member(
      userId: map['user_id']?.toString(),
      name: map['name']?.toString() ?? 'Unknown',
      phone: map['phone']?.toString(),
      shareAmount: (map['share_amount'] as num?)?.toDouble() ?? 0.0,
      paidAmount: ((map['paid_amount'] as num?)?.toDouble() ?? 0.0).obs,
      settledAmount: (map['settled_amount'] as num?)?.toDouble() ?? 0.0,
      percentage: (map['percentage'] as num?)?.toDouble(),
      isPaid: (map['is_paid'] as bool? ?? false).obs,
      netBalance: (map['net_balance'] as num?)?.toDouble(),
    );
  }
}

class GroupSplitExpense {
  String? id;
  String name;
  double amount;
  String? paidBy;
  String? paidByPhone;
  DateTime? date;
  String? splitType; // null (inherit group), 'equal', 'unequal', 'percentage'
  List<String>? splitAmong; // null/empty = all members
  Map<String, double>? memberShares;
  String? addedBy;
  String? notes;

  GroupSplitExpense({
    this.id,
    required this.name,
    required this.amount,
    this.paidBy,
    this.paidByPhone,
    this.date,
    this.splitType,
    this.splitAmong,
    this.memberShares,
    this.addedBy,
    this.notes,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null && id!.isNotEmpty) 'id': id,
      'name': name,
      'amount': amount,
      if (paidBy != null && paidBy!.isNotEmpty) 'paid_by': paidBy,
      if (paidByPhone != null && paidByPhone!.isNotEmpty)
        'paid_by_phone': paidByPhone,
      if (date != null) 'date': date!.toIso8601String(),
      if (splitType != null && splitType!.isNotEmpty) 'split_type': splitType,
      if (splitAmong != null && splitAmong!.isNotEmpty)
        'split_among': splitAmong,
      if (memberShares != null && memberShares!.isNotEmpty)
        'member_shares': memberShares,
      if (addedBy != null && addedBy!.isNotEmpty) 'added_by': addedBy,
      if (notes != null && notes!.isNotEmpty) 'notes': notes,
    };
  }

  factory GroupSplitExpense.fromMap(Map<String, dynamic> map) {
    DateTime? parsedDate;
    final rawDate = map['date'];
    if (rawDate is String && rawDate.isNotEmpty) {
      parsedDate = DateTime.tryParse(rawDate);
    }

    List<String>? parsedAmong;
    if (map['split_among'] is List) {
      parsedAmong = (map['split_among'] as List)
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .toList();
    }

    Map<String, double>? parsedShares;
    if (map['member_shares'] is Map) {
      parsedShares = {};
      (map['member_shares'] as Map).forEach((k, v) {
        if (v is num) {
          parsedShares![k.toString()] = v.toDouble();
        }
      });
    }

    return GroupSplitExpense(
      id: map['id']?.toString(),
      name: map['name']?.toString() ?? '',
      amount: (map['amount'] as num?)?.toDouble() ?? 0.0,
      paidBy: map['paid_by']?.toString(),
      paidByPhone: map['paid_by_phone']?.toString(),
      date: parsedDate,
      splitType: map['split_type']?.toString(),
      splitAmong: parsedAmong,
      memberShares: parsedShares,
      addedBy: map['added_by']?.toString(),
      notes: map['notes']?.toString(),
    );
  }

  GroupSplitExpense copyWith({
    String? id,
    String? name,
    double? amount,
    String? paidBy,
    String? paidByPhone,
    DateTime? date,
    String? splitType,
    List<String>? splitAmong,
    Map<String, double>? memberShares,
    String? addedBy,
    String? notes,
  }) {
    return GroupSplitExpense(
      id: id ?? this.id,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      paidBy: paidBy ?? this.paidBy,
      paidByPhone: paidByPhone ?? this.paidByPhone,
      date: date ?? this.date,
      splitType: splitType ?? this.splitType,
      splitAmong: splitAmong ?? this.splitAmong,
      memberShares: memberShares ?? this.memberShares,
      addedBy: addedBy ?? this.addedBy,
      notes: notes ?? this.notes,
    );
  }
}

class GroupSplit {
  String id;
  String userId;
  String title;
  double totalAmount;
  String splitType; // equal, unequal, percentage
  DateTime date;
  RxList<Member> members;
  RxList<GroupSplitExpense> expenses;
  DateTime createdAt;

  GroupSplit({
    required this.id,
    required this.userId,
    required this.title,
    required this.totalAmount,
    required this.splitType,
    required this.date,
    required RxList<Member> members,
    required RxList<GroupSplitExpense> expenses,
    required this.createdAt,
  })  : members = members,
        expenses = expenses;

  double get collectedAmount {
    double sum = 0.0;
    for (final member in members) {
      if (member.isPaid.value && member.paidAmount.value <= 0) {
        sum += member.shareAmount;
      } else {
        sum += member.paidAmount.value.clamp(0.0, member.shareAmount);
      }
    }
    return sum;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'total_amount': totalAmount,
      'split_type': splitType,
      'date': date.toIso8601String(),
      'members': members.map((e) => e.toMap()).toList(),
      'expenses': expenses.map((e) => e.toMap()).toList(),
      'created_at': createdAt.toIso8601String(),
    };
  }

  void applyFrom(GroupSplit updated) {
    title = updated.title;
    totalAmount = updated.totalAmount;
    splitType = updated.splitType;
    date = updated.date;
    members.assignAll(updated.members);
    expenses.assignAll(updated.expenses);
  }

  factory GroupSplit.fromMap(Map<String, dynamic> map, String id) {
    DateTime parseDate(dynamic d) {
      if (d == null) return DateTime.now();
      if (d is String) {
        try {
          return DateTime.parse(d);
        } catch (e) {
          return DateTime.now();
        }
      }
      return DateTime.now();
    }

    final rawMembers = map['members'] as List<dynamic>? ?? [];
    final parsedMembers = rawMembers
        .map((e) => Member.fromMap(Map<String, dynamic>.from(e)))
        .toList();

    final rawExpenses = map['expenses'] as List<dynamic>? ?? [];
    final parsedExpenses = rawExpenses
        .map((e) => GroupSplitExpense.fromMap(Map<String, dynamic>.from(e)))
        .toList();

    return GroupSplit(
      id: id,
      userId: map['user_id']?.toString() ?? '',
      title: map['title']?.toString() ?? '',
      totalAmount: (map['total_amount'] as num?)?.toDouble() ?? 0.0,
      splitType: map['split_type']?.toString() ?? 'equal',
      date: parseDate(map['date']),
      members: RxList<Member>.from(parsedMembers),
      expenses: RxList<GroupSplitExpense>.from(parsedExpenses),
      createdAt: parseDate(map['created_at']),
    );
  }
}
