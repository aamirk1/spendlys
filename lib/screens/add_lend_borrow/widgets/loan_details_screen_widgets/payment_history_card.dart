import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:spendly/models/loan_modal.dart';
import 'package:spendly/utils/colors.dart';

class PaymentHistoryCard extends StatelessWidget {
  const PaymentHistoryCard({super.key, required this.loan});
  final Loan loan;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              "payment_history".tr,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: theme.textTheme.titleLarge?.color,
              ),
            ),
            Obx(() {
              final hasAdditions = loan.paymentHistory.any((e) =>
                  e['entry_type'] == 'addition' ||
                  e['entry_type'] == 'initial');
              final countLabel = hasAdditions
                  ? "${loan.paymentHistory.length} Entries"
                  : "${loan.paymentHistory.length} ${"payments_count".tr}";
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.2)),
                ),
                child: Text(
                  countLabel,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              );
            }),
          ],
        ),
        const SizedBox(height: 14),
        Obx(() {
          if (loan.paymentHistory.isEmpty) {
            return Container(
              padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 20),
              width: double.infinity,
              decoration: BoxDecoration(
                color: theme.cardColor,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.06)
                      : Colors.grey.shade100,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.12 : 0.025),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.dividerColor.withValues(alpha: 0.06),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.history_toggle_off_rounded,
                      size: 34,
                      color: theme.disabledColor.withValues(alpha: 0.45),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "no_payments_yet".tr,
                    style: TextStyle(
                      color: theme.disabledColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            );
          }

          final reversedHistory = loan.paymentHistory.reversed.toList();

          return ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: reversedHistory.length,
            separatorBuilder: (context, index) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final payment = reversedHistory[index];
              final amount = (payment['amount'] as num?)?.toDouble() ?? 0.0;
              final timestamp = payment['timestamp'];
              final entryType = payment['entry_type']?.toString() ?? 'payment';
              final note = payment['note']?.toString();
              final paymentMode = payment['payment_mode']?.toString();

              final bool isAddition = entryType == 'addition';
              final bool isInitial = entryType == 'initial';
              final Color accentColor = isAddition
                  ? const Color(0xFFD97706)
                  : (isInitial ? AppColors.primary : const Color(0xFF16A34A));
              final IconData entryIcon = isAddition
                  ? Icons.add_circle_outline_rounded
                  : (isInitial
                      ? Icons.account_balance_wallet_rounded
                      : Icons.payments_rounded);
              final String entryTitle = isAddition
                  ? "Amount Added"
                  : (isInitial ? "Initial Loan" : "payment_received".tr);
              final String badgeText = isAddition
                  ? "ADDED"
                  : (isInitial ? "INITIAL" : "SUCCESS".tr);
              final String amountText =
                  "${isAddition ? '+' : ''}₹${NumberFormat('#,##,###.##').format(amount)}";

              String formattedDate = "na".tr;
              if (timestamp != null) {
                if (timestamp is DateTime) {
                  formattedDate =
                      DateFormat('dd MMM, yyyy • hh:mm a').format(timestamp);
                } else if (timestamp is String) {
                  final dt = DateTime.tryParse(timestamp);
                  if (dt != null) {
                    formattedDate =
                        DateFormat('dd MMM, yyyy • hh:mm a').format(dt);
                  }
                }
              }

              final metaParts = <String>[
                if (paymentMode != null && paymentMode.isNotEmpty) paymentMode,
                if (note != null && note.isNotEmpty) note,
              ];

              return Container(
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isDark
                        ? Colors.white.withValues(alpha: 0.06)
                        : Colors.grey.shade100,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color:
                          Colors.black.withValues(alpha: isDark ? 0.14 : 0.03),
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
                        Container(width: 4, color: accentColor),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 14),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color:
                                        accentColor.withValues(alpha: 0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    entryIcon,
                                    color: accentColor,
                                    size: 20,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        entryTitle,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        formattedDate,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                          color: theme.textTheme.bodySmall
                                              ?.color
                                              ?.withValues(alpha: 0.7),
                                        ),
                                      ),
                                      if (metaParts.isNotEmpty) ...[
                                        const SizedBox(height: 3),
                                        Text(
                                          metaParts.join(' • '),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: theme
                                                .textTheme.bodySmall?.color
                                                ?.withValues(alpha: 0.8),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      amountText,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 16,
                                        color: accentColor,
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: accentColor.withValues(
                                            alpha: 0.12),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        badgeText,
                                        style: TextStyle(
                                          fontSize: 8.5,
                                          fontWeight: FontWeight.w900,
                                          color: accentColor,
                                          letterSpacing: 0.4,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        }),
      ],
    );
  }
}
