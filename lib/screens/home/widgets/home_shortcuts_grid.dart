import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:get/get.dart';
import 'package:spendly/models/myuser.dart';
import 'package:spendly/res/routes/routes_name.dart';
import 'package:spendly/screens/home/widgets/pressable_scale.dart';
import 'package:spendly/screens/home/views/profile_screens/feedback_screen.dart';
import 'package:spendly/utils/colors.dart';

enum ShortcutCategory { all, personal, business, more }

class _ShortcutItem {
  final String labelKey;
  final IconData icon;
  final Color color;
  final ShortcutCategory category;
  final VoidCallback onTap;

  const _ShortcutItem({
    required this.labelKey,
    required this.icon,
    required this.color,
    required this.category,
    required this.onTap,
  });
}

class HomeShortcutsGrid extends StatefulWidget {
  final MyUser myUser;
  final ValueChanged<int>? onSwitchTab;

  const HomeShortcutsGrid({
    super.key,
    required this.myUser,
    this.onSwitchTab,
  });

  @override
  State<HomeShortcutsGrid> createState() => _HomeShortcutsGridState();
}

class _HomeShortcutsGridState extends State<HomeShortcutsGrid> {
  ShortcutCategory _selectedCategory = ShortcutCategory.all;

  List<_ShortcutItem> _allShortcuts() {
    return [
      // Personal / Money
      _ShortcutItem(
        labelKey: 'add_income',
        icon: Icons.south_west_rounded,
        color: const Color(0xFF16A34A),
        category: ShortcutCategory.personal,
        onTap: () => Get.toNamed(
          RoutesName.incomeExpenseHome,
          arguments: {'initialIndex': 0},
        ),
      ),
      _ShortcutItem(
        labelKey: 'add_expense',
        icon: Icons.north_east_rounded,
        color: const Color(0xFFEF4444),
        category: ShortcutCategory.personal,
        onTap: () => Get.toNamed(
          RoutesName.incomeExpenseHome,
          arguments: {'initialIndex': 1},
        ),
      ),
      _ShortcutItem(
        labelKey: 'all_income',
        icon: Icons.account_balance_wallet_rounded,
        color: const Color(0xFF059669),
        category: ShortcutCategory.personal,
        onTap: () => Get.toNamed(RoutesName.viewAllIncome),
      ),
      _ShortcutItem(
        labelKey: 'all_expense',
        icon: Icons.receipt_rounded,
        color: const Color(0xFFF97316),
        category: ShortcutCategory.personal,
        onTap: () => Get.toNamed(RoutesName.viewAllExpenses),
      ),
      _ShortcutItem(
        labelKey: 'lent_borrowed',
        icon: Icons.handshake_rounded,
        color: const Color(0xFF2563EB),
        category: ShortcutCategory.personal,
        onTap: () => Get.toNamed(
          RoutesName.addLendBorrowView,
          arguments: widget.myUser,
        ),
      ),
      _ShortcutItem(
        labelKey: 'add_loan',
        icon: Icons.add_card_rounded,
        color: const Color(0xFF0284C7),
        category: ShortcutCategory.personal,
        onTap: () => Get.toNamed(
          RoutesName.addLoanScreen,
          arguments: widget.myUser,
        ),
      ),
      _ShortcutItem(
        labelKey: 'group_splits',
        icon: CupertinoIcons.person_3_fill,
        color: const Color(0xFF7C3AED),
        category: ShortcutCategory.personal,
        onTap: () => Get.toNamed(RoutesName.groupSplitList),
      ),
      _ShortcutItem(
        labelKey: 'new_split',
        icon: Icons.group_add_rounded,
        color: const Color(0xFF9333EA),
        category: ShortcutCategory.personal,
        onTap: () => Get.toNamed(RoutesName.addGroupSplit),
      ),

      // Business
      _ShortcutItem(
        labelKey: 'business_center',
        icon: Icons.storefront_rounded,
        color: const Color(0xFF5F33E1),
        category: ShortcutCategory.business,
        onTap: () => Get.toNamed(RoutesName.businessHome),
      ),
      _ShortcutItem(
        labelKey: 'create_invoice',
        icon: Icons.post_add_rounded,
        color: const Color(0xFFEA580C),
        category: ShortcutCategory.business,
        onTap: () => Get.toNamed(RoutesName.createInvoice),
      ),
      _ShortcutItem(
        labelKey: 'all_invoices',
        icon: Icons.receipt_long_rounded,
        color: const Color(0xFFD97706),
        category: ShortcutCategory.business,
        onTap: () => Get.toNamed(RoutesName.invoiceList),
      ),
      _ShortcutItem(
        labelKey: 'create_quotation',
        icon: Icons.request_quote_rounded,
        color: const Color(0xFF0891B2),
        category: ShortcutCategory.business,
        onTap: () => Get.toNamed(RoutesName.createQuotation),
      ),
      _ShortcutItem(
        labelKey: 'all_quotations',
        icon: Icons.description_rounded,
        color: const Color(0xFF0D9488),
        category: ShortcutCategory.business,
        onTap: () => Get.toNamed(RoutesName.quotationList),
      ),
      _ShortcutItem(
        labelKey: 'customers',
        icon: Icons.people_alt_rounded,
        color: const Color(0xFF4F46E5),
        category: ShortcutCategory.business,
        onTap: () => Get.toNamed(RoutesName.customersList),
      ),
      _ShortcutItem(
        labelKey: 'add_customer',
        icon: Icons.person_add_alt_1_rounded,
        color: const Color(0xFF6366F1),
        category: ShortcutCategory.business,
        onTap: () => Get.toNamed(RoutesName.addCustomer),
      ),
      _ShortcutItem(
        labelKey: 'inventory',
        icon: Icons.inventory_2_rounded,
        color: const Color(0xFF0F766E),
        category: ShortcutCategory.business,
        onTap: () => Get.toNamed(RoutesName.inventoryList),
      ),
      _ShortcutItem(
        labelKey: 'add_product',
        icon: Icons.add_box_rounded,
        color: const Color(0xFF14B8A6),
        category: ShortcutCategory.business,
        onTap: () => Get.toNamed(RoutesName.addProduct),
      ),
      _ShortcutItem(
        labelKey: 'business_profile',
        icon: Icons.business_rounded,
        color: const Color(0xFF3B82F6),
        category: ShortcutCategory.business,
        onTap: () => Get.toNamed(RoutesName.businessProfile),
      ),

      // Account & More
      _ShortcutItem(
        labelKey: 'global_ledger',
        icon: Icons.menu_book_rounded,
        color: const Color(0xFF009688),
        category: ShortcutCategory.more,
        onTap: () {
          if (widget.onSwitchTab != null) {
            widget.onSwitchTab!(2);
          } else {
            Get.offAllNamed(
              RoutesName.homeView,
              arguments: {'myUser': widget.myUser, 'index': 2},
            );
          }
        },
      ),
      _ShortcutItem(
        labelKey: 'messages',
        icon: CupertinoIcons.chat_bubble_2_fill,
        color: const Color(0xFF6366F1),
        category: ShortcutCategory.more,
        onTap: () => Get.toNamed(RoutesName.chatListView),
      ),
      _ShortcutItem(
        labelKey: 'notifications',
        icon: Icons.notifications_active_rounded,
        color: const Color(0xFFF59E0B),
        category: ShortcutCategory.more,
        onTap: () => Get.toNamed(RoutesName.notificationsScreen),
      ),
      _ShortcutItem(
        labelKey: 'profile',
        icon: CupertinoIcons.person_crop_circle_fill,
        color: const Color(0xFFEC4899),
        category: ShortcutCategory.more,
        onTap: () => Get.toNamed(
          RoutesName.profileView,
          arguments: widget.myUser,
        ),
      ),
      _ShortcutItem(
        labelKey: 'edit_profile',
        icon: Icons.manage_accounts_rounded,
        color: const Color(0xFF8B5CF6),
        category: ShortcutCategory.more,
        onTap: () => Get.toNamed(
          RoutesName.editProfile,
          arguments: widget.myUser,
        ),
      ),
      _ShortcutItem(
        labelKey: 'language',
        icon: Icons.translate_rounded,
        color: AppColors.primary,
        category: ShortcutCategory.more,
        onTap: () => Get.toNamed(
          RoutesName.languageSelection,
          arguments: {'myUser': widget.myUser, 'fromSettings': true},
        ),
      ),
      _ShortcutItem(
        labelKey: 'app_settings',
        icon: Icons.settings_rounded,
        color: const Color(0xFF64748B),
        category: ShortcutCategory.more,
        onTap: () => Get.toNamed(RoutesName.appSettingScreen),
      ),
      _ShortcutItem(
        labelKey: 'go_premium',
        icon: Icons.workspace_premium_rounded,
        color: const Color(0xFFD97706),
        category: ShortcutCategory.more,
        onTap: () => Get.toNamed(RoutesName.premiumView),
      ),
      _ShortcutItem(
        labelKey: 'need_help',
        icon: Icons.support_agent_rounded,
        color: const Color(0xFF10B981),
        category: ShortcutCategory.more,
        onTap: () => Get.toNamed(RoutesName.needHelpScreen),
      ),
      _ShortcutItem(
        labelKey: 'feedback',
        icon: Icons.rate_review_rounded,
        color: const Color(0xFFE11D48),
        category: ShortcutCategory.more,
        onTap: () => Get.to(() => const FeedbackScreen()),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final allItems = _allShortcuts();
    final visibleItems = _selectedCategory == ShortcutCategory.all
        ? allItems
        : allItems.where((e) => e.category == _selectedCategory).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'all_shortcuts'.tr,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: theme.textTheme.titleLarge?.color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'quick_navigation'.tr,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: isDark ? Colors.white54 : Colors.grey.shade600,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(isDark ? 0.16 : 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${visibleItems.length}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              _buildFilterChip(ShortcutCategory.all, 'all'.tr, isDark),
              const SizedBox(width: 8),
              _buildFilterChip(
                  ShortcutCategory.personal, 'personal'.tr, isDark),
              const SizedBox(width: 8),
              _buildFilterChip(
                  ShortcutCategory.business, 'business'.tr, isDark),
              const SizedBox(width: 8),
              _buildFilterChip(
                  ShortcutCategory.more, 'more_options'.tr, isDark),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isDark
                  ? Colors.white.withOpacity(0.06)
                  : Colors.grey.shade100,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.18 : 0.03),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, anim) {
              return FadeTransition(
                opacity: anim,
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.97, end: 1.0).animate(anim),
                  child: child,
                ),
              );
            },
            child: GridView.builder(
              key: ValueKey(_selectedCategory),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: visibleItems.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                mainAxisSpacing: 14,
                crossAxisSpacing: 8,
                childAspectRatio: 0.84,
              ),
              itemBuilder: (context, index) {
                final item = visibleItems[index];
                return AnimationConfiguration.staggeredGrid(
                  position: index,
                  columnCount: 4,
                  duration: const Duration(milliseconds: 280),
                  child: ScaleAnimation(
                    scale: 0.9,
                    child: FadeInAnimation(
                      child: _buildShortcutTile(context, item, isDark),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip(
      ShortcutCategory category, String label, bool isDark) {
    final isSelected = _selectedCategory == category;
    return PressableScale(
      onTap: () {
        if (_selectedCategory != category) {
          setState(() {
            _selectedCategory = category;
          });
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: isSelected
              ? const LinearGradient(
                  colors: [AppColors.primary, AppColors.secondary],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isSelected
              ? null
              : (isDark ? Colors.white.withOpacity(0.06) : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? Colors.transparent
                : (isDark
                    ? Colors.white.withOpacity(0.08)
                    : Colors.grey.shade200),
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withOpacity(0.25),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  )
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
            color: isSelected
                ? Colors.white
                : (isDark ? Colors.white70 : Colors.grey.shade700),
          ),
        ),
      ),
    );
  }

  Widget _buildShortcutTile(
      BuildContext context, _ShortcutItem item, bool isDark) {
    return PressableScale(
      onTap: item.onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: item.color.withOpacity(isDark ? 0.18 : 0.11),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: item.color.withOpacity(isDark ? 0.28 : 0.16),
                width: 1,
              ),
            ),
            child: Icon(
              item.icon,
              color: item.color,
              size: 23,
            ),
          ),
          const SizedBox(height: 6),
          Expanded(
            child: Text(
              item.labelKey.tr,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                height: 1.15,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white.withOpacity(0.88) : Colors.grey.shade800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
