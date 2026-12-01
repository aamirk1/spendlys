import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spendly/res/routes/routes_name.dart';
import 'pressable_scale.dart';

class QuickActionsRow extends StatelessWidget {
  const QuickActionsRow({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border: isDark
            ? Border.all(color: Colors.white.withOpacity(0.06))
            : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.16 : 0.03),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _quickActionButton(
            context: context,
            icon: Icons.file_download_outlined,
            label: 'all_income'.tr,
            color: Colors.green,
            bgColor: Colors.green.withOpacity(isDark ? 0.18 : 0.1),
            onTap: () => Get.toNamed(RoutesName.viewAllIncome),
          ),
          _quickActionDivider(isDark),
          _quickActionButton(
            context: context,
            icon: CupertinoIcons.arrow_right_arrow_left,
            label: 'all_expense'.tr,
            color: Colors.redAccent,
            bgColor: Colors.red.withOpacity(isDark ? 0.18 : 0.1),
            onTap: () => Get.toNamed(RoutesName.viewAllExpenses),
          ),
          _quickActionDivider(isDark),
          _quickActionButton(
            context: context,
            icon: Icons.receipt_long_outlined,
            label: 'create_invoice'.tr,
            color: Colors.orange,
            bgColor: Colors.orange.withOpacity(isDark ? 0.18 : 0.1),
            onTap: () => Get.toNamed(RoutesName.createInvoice),
          ),
          _quickActionDivider(isDark),
          _quickActionButton(
            context: context,
            icon: CupertinoIcons.person_3,
            label: 'split_bills'.tr,
            color: Colors.deepPurple,
            bgColor: Colors.deepPurple.withOpacity(isDark ? 0.22 : 0.1),
            onTap: () => Get.toNamed(RoutesName.groupSplitList),
          ),
        ],
      ),
    );
  }

  Widget _quickActionDivider(bool isDark) {
    return Container(
      width: 1,
      height: 40,
      color: isDark ? Colors.white10 : Colors.grey.shade100,
    );
  }

  Widget _quickActionButton({
    required BuildContext context,
    required IconData icon,
    required String label,
    required Color color,
    required Color bgColor,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: PressableScale(
        onTap: onTap,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: bgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : Colors.grey.shade800,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            )
          ],
        ),
      ),
    );
  }
}
