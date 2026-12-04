import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:spendly/models/myuser.dart';
import 'package:spendly/res/routes/routes_name.dart';
import 'pressable_scale.dart';

class QuickActionsRow extends StatelessWidget {
  final MyUser? myUser;
  final ValueChanged<int>? onSwitchTab;

  const QuickActionsRow({
    super.key,
    this.myUser,
    this.onSwitchTab,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final resolvedUser = myUser ?? MyUser.fromStorage();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(24),
        border:
            isDark ? Border.all(color: Colors.white.withOpacity(0.06)) : null,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.16 : 0.03),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _quickActionButton(
                context: context,
                icon: Icons.south_west_rounded,
                label: 'add_income'.tr,
                color: const Color(0xFF16A34A),
                bgColor:
                    const Color(0xFF16A34A).withOpacity(isDark ? 0.18 : 0.1),
                onTap: () => Get.toNamed(
                  RoutesName.incomeExpenseHome,
                  arguments: {'initialIndex': 0},
                ),
              ),
              _quickActionDivider(isDark),
              _quickActionButton(
                context: context,
                icon: Icons.north_east_rounded,
                label: 'add_expense'.tr,
                color: Colors.redAccent,
                bgColor: Colors.red.withOpacity(isDark ? 0.18 : 0.1),
                onTap: () => Get.toNamed(
                  RoutesName.incomeExpenseHome,
                  arguments: {'initialIndex': 1},
                ),
              ),
              _quickActionDivider(isDark),
              _quickActionButton(
                context: context,
                icon: Icons.add_card_rounded,
                label: 'loan'.tr,
                color: const Color(0xFF0284C7),
                bgColor:
                    const Color(0xFF0284C7).withOpacity(isDark ? 0.18 : 0.1),
                onTap: () => Get.toNamed(
                  RoutesName.addLendBorrowView,
                  arguments: resolvedUser,
                ),
              ),
              _quickActionDivider(isDark),
              _quickActionButton(
                context: context,
                icon: CupertinoIcons.person_3_fill,
                label: 'group_splits'.tr,
                color: Colors.deepPurple,
                bgColor: Colors.deepPurple.withOpacity(isDark ? 0.22 : 0.1),
                onTap: () => Get.toNamed(RoutesName.groupSplitList),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            child: Divider(
              height: 1,
              color: isDark ? Colors.white10 : Colors.grey.shade100,
            ),
          ),
          Row(
            children: [
              _quickActionButton(
                context: context,
                icon: Icons.account_balance_wallet_rounded,
                label: 'all_income'.tr,
                color: const Color(0xFF059669),
                bgColor:
                    const Color(0xFF059669).withOpacity(isDark ? 0.18 : 0.1),
                onTap: () => Get.toNamed(RoutesName.viewAllIncome),
              ),
              _quickActionDivider(isDark),
              _quickActionButton(
                context: context,
                icon: Icons.receipt_rounded,
                label: 'all_expense'.tr,
                color: const Color(0xFFF97316),
                bgColor:
                    const Color(0xFFF97316).withOpacity(isDark ? 0.18 : 0.1),
                onTap: () => Get.toNamed(RoutesName.viewAllExpenses),
              ),
              _quickActionDivider(isDark),
              _quickActionButton(
                context: context,
                icon: Icons.storefront_rounded,
                label: 'business_center'.tr,
                color: const Color(0xFF5F33E1),
                bgColor:
                    const Color(0xFF5F33E1).withOpacity(isDark ? 0.18 : 0.1),
                onTap: () {
                  if (onSwitchTab != null) {
                    onSwitchTab!(1);
                  } else {
                    Get.toNamed(RoutesName.businessHome);
                  }
                },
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
            ],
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
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: bgColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10.5,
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
