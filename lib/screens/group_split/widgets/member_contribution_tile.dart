import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spendly/models/group_split_model.dart';
import 'package:spendly/screens/home/widgets/pressable_scale.dart';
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

      return AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: isPaid
              ? Colors.green.withOpacity(isDark ? 0.08 : 0.03)
              : theme.cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isPaid
                ? Colors.green.withOpacity(0.28)
                : (isDark
                    ? Colors.white.withOpacity(0.07)
                    : Colors.grey.shade200),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(isDark ? 0.14 : 0.025),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Transform.scale(
              scale: 0.92,
              child: Checkbox(
                value: isPaid,
                activeColor: Colors.green.shade600,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
                onChanged: (_) => onTogglePaid(),
              ),
            ),
            const SizedBox(width: 4),
            AnimatedContainer(
              duration: const Duration(milliseconds: 260),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isPaid
                    ? Colors.green.withOpacity(isDark ? 0.18 : 0.1)
                    : AppColors.primary.withOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(
                  color: isPaid
                      ? Colors.green.withOpacity(0.3)
                      : AppColors.primary.withOpacity(0.24),
                  width: 1,
                ),
              ),
              child: Center(
                child: initials.isNotEmpty
                    ? Text(
                        initials,
                        style: TextStyle(
                          color: isPaid
                              ? Colors.green.shade700
                              : AppColors.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12.5,
                        ),
                      )
                    : Icon(
                        Icons.person_rounded,
                        color: isPaid
                            ? Colors.green.shade600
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
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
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
                PressableScale(
                  onTap: onRecordPayment ?? onTogglePaid,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    transitionBuilder: (child, anim) => ScaleTransition(
                      scale: anim,
                      child: FadeTransition(opacity: anim, child: child),
                    ),
                    child: Container(
                      key: ValueKey(isPaid),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: isPaid
                            ? Colors.green.withOpacity(0.14)
                            : Colors.orange.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isPaid ? 'Paid' : 'Pending',
                        style: TextStyle(
                          color: isPaid
                              ? Colors.green.shade700
                              : Colors.orange.shade700,
                          fontWeight: FontWeight.bold,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: !isPaid
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const SizedBox(width: 8),
                        PressableScale(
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
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      );
    });
  }
}
