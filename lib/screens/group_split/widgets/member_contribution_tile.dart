import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spendly/models/group_split_model.dart';
import 'package:spendly/utils/colors.dart';

class MemberContributionTile extends StatelessWidget {
  final Member member;
  final VoidCallback onTogglePaid;
  final VoidCallback onNotify;
  final VoidCallback? onRecordPayment;

  const MemberContributionTile({
    required this.member,
    required this.onTogglePaid,
    required this.onNotify,
    this.onRecordPayment,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Obx(() {
      final isPaid = member.isPaid.value;
      final paid = member.paidAmount.value;
      final share = member.shareAmount;
      final net = member.effectiveNetBalance;
      final name = member.name;
      final String initials = name.length >= 2
          ? name.substring(0, 2).toUpperCase()
          : name.isNotEmpty
              ? name.substring(0, 1).toUpperCase()
              : "";

      final bool getsBack = net > 0.05;
      final bool owes = net < -0.05;

      return Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark
                ? Colors.white.withOpacity(0.07)
                : (isPaid ? Colors.grey.shade100 : Colors.grey.shade200),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.14 : 0.02),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Transform.scale(
              scale: 0.9,
              child: Checkbox(
                value: isPaid,
                activeColor: Colors.green.shade600,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(4),
                ),
                onChanged: (_) => onTogglePaid(),
              ),
            ),
            const SizedBox(width: 4),
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isPaid
                    ? (isDark ? Colors.white10 : Colors.grey.shade50)
                    : AppColors.primary.withOpacity(0.08),
                shape: BoxShape.circle,
                border: Border.all(
                  color: isPaid
                      ? (isDark ? Colors.white12 : Colors.grey.shade200)
                      : AppColors.primary.withOpacity(0.2),
                  width: 1,
                ),
              ),
              child: Center(
                child: initials.isNotEmpty
                    ? Text(
                        initials,
                        style: TextStyle(
                          color: isPaid
                              ? (isDark ? Colors.white54 : Colors.grey.shade500)
                              : AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      )
                    : Icon(
                        Icons.person_rounded,
                        color: isPaid
                            ? Colors.grey.shade400
                            : AppColors.primary,
                        size: 16,
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: isDark ? Colors.white : Colors.grey.shade800,
                    ),
                  ),
                  if (member.phone != null && member.phone!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      member.phone!,
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white54 : Colors.grey.shade500,
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        'Paid ₹${paid.toStringAsFixed(0)}',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.white60 : Colors.grey.shade600,
                        ),
                      ),
                      if (getsBack)
                        Text(
                          '• Gets back ₹${net.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.green.shade600,
                          ),
                        )
                      else if (owes)
                        Text(
                          '• Owes ₹${net.abs().toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Colors.orange.shade700,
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
                  '₹${share.toStringAsFixed(0)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: isDark ? Colors.white : Colors.grey.shade800,
                  ),
                ),
                const SizedBox(height: 4),
                GestureDetector(
                  onTap: onRecordPayment ?? onTogglePaid,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: isPaid
                          ? Colors.green.withOpacity(0.12)
                          : Colors.orange.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      isPaid ? 'Paid' : 'Pending',
                      style: TextStyle(
                        color: isPaid
                            ? Colors.green.shade700
                            : Colors.orange.shade700,
                        fontWeight: FontWeight.bold,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (!isPaid) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onNotify,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.notifications_active_rounded,
                    color: Colors.orangeAccent,
                    size: 16,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    });
  }
}
