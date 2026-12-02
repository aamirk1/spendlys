import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:spendly/core/services/notification_service.dart';
import 'package:spendly/models/notification_model.dart';
import 'package:spendly/screens/home/widgets/pressable_scale.dart';
import 'package:spendly/utils/colors.dart';

enum _NotifFilter { all, push, local }

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationService notificationService =
      Get.find<NotificationService>();
  _NotifFilter _filter = _NotifFilter.all;
  List<Map<String, dynamic>> _upcomingReminders = const [];
  bool _showUpcoming = false;

  @override
  void initState() {
    super.initState();
    _syncAll();
  }

  Future<void> _syncAll() async {
    await notificationService.syncDueLocalNotifications();
    final upcoming = await notificationService.getUpcomingLocalReminders();
    if (mounted) {
      setState(() => _upcomingReminders = upcoming);
    }
  }

  List<NotificationModel> _filteredList(List<NotificationModel> all) {
    switch (_filter) {
      case _NotifFilter.push:
        return all.where((n) => n.source == 'push').toList();
      case _NotifFilter.local:
        return all.where((n) => n.source == 'local').toList();
      case _NotifFilter.all:
        return all;
    }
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
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 20,
            color: isDark ? Colors.white : Colors.black87,
          ),
          onPressed: () => Get.back(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Notifications',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            Text(
              'Push alerts, reminders & updates',
              style: TextStyle(
                fontSize: 11,
                color: isDark ? Colors.white54 : Colors.grey.shade500,
              ),
            ),
          ],
        ),
        actions: [
          Obx(() => notificationService.unreadCount > 0
              ? TextButton(
                  onPressed: notificationService.markAllAsRead,
                  child: const Text(
                    'Mark read',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  ),
                )
              : const SizedBox.shrink()),
          Obx(() => notificationService.notifications.isNotEmpty
              ? IconButton(
                  tooltip: 'Clear All',
                  onPressed: () =>
                      _showClearAllConfirm(context, notificationService),
                  icon: const Icon(Icons.delete_sweep_rounded,
                      color: Colors.redAccent),
                )
              : const SizedBox.shrink()),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _syncAll,
          child: Obx(() {
            final all = notificationService.notifications;
            final filtered = _filteredList(all);

            return Column(
              children: [
                _buildFilterBar(all, isDark),
                if (_upcomingReminders.isNotEmpty)
                  _buildUpcomingSection(isDark),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 240),
                    child: filtered.isEmpty
                        ? _buildEmptyState(isDark)
                        : AnimationLimiter(
                            key: ValueKey(_filter),
                            child: ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(
                                parent: BouncingScrollPhysics(),
                              ),
                              padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                              itemCount: filtered.length,
                              itemBuilder: (context, index) {
                                final notification = filtered[index];
                                return AnimationConfiguration.staggeredList(
                                  position: index,
                                  duration: const Duration(milliseconds: 320),
                                  child: SlideAnimation(
                                    verticalOffset: 24.0,
                                    child: FadeInAnimation(
                                      child: _buildNotificationCard(
                                        context,
                                        notification,
                                        isDark,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                  ),
                ),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildFilterBar(List<NotificationModel> all, bool isDark) {
    final pushCount = all.where((n) => n.source == 'push').length;
    final localCount = all.where((n) => n.source == 'local').length;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Row(
        children: [
          _filterPill(_NotifFilter.all, 'All (${all.length})', isDark),
          const SizedBox(width: 8),
          _filterPill(_NotifFilter.push, 'Push ($pushCount)', isDark),
          const SizedBox(width: 8),
          _filterPill(
              _NotifFilter.local, 'Local & Reminders ($localCount)', isDark),
        ],
      ),
    );
  }

  Widget _filterPill(_NotifFilter value, String label, bool isDark) {
    final selected = _filter == value;
    return PressableScale(
      onTap: () {
        if (_filter != value) setState(() => _filter = value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [AppColors.primary, AppColors.secondary],
                )
              : null,
          color: selected
              ? null
              : (isDark ? Colors.white.withOpacity(0.06) : Colors.white),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? Colors.transparent
                : (isDark
                    ? Colors.white.withOpacity(0.08)
                    : Colors.grey.shade200),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.bold : FontWeight.w600,
            color: selected
                ? Colors.white
                : (isDark ? Colors.white70 : Colors.grey.shade700),
          ),
        ),
      ),
    );
  }

  Widget _buildUpcomingSection(bool isDark) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 2, 16, 8),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(isDark ? 0.16 : 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => setState(() => _showUpcoming = !_showUpcoming),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  const Icon(Icons.alarm_rounded,
                      size: 18, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${_upcomingReminders.length} Scheduled Local ${_upcomingReminders.length == 1 ? 'Reminder' : 'Reminders'}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                  Icon(
                    _showUpcoming
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: _showUpcoming
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                    child: Column(
                      children: _upcomingReminders.take(5).map((r) {
                        final dt = DateTime.tryParse(
                            r['scheduledTime']?.toString() ?? '');
                        final timeLabel = dt != null
                            ? DateFormat('dd MMM, h:mm a').format(dt)
                            : 'Scheduled';
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Row(
                            children: [
                              const Icon(Icons.schedule_rounded,
                                  size: 14, color: AppColors.primary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  r['title']?.toString() ?? 'Reminder',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                timeLabel,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? Colors.white60
                                      : Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(
      BuildContext context, NotificationModel notification, bool isDark) {
    final theme = Theme.of(context);
    final accent = _getAccentColor(notification);
    final isLocal = notification.isLocal;

    return Dismissible(
      key: ValueKey(notification.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) =>
          notificationService.deleteNotification(notification.id),
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.only(right: 20),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: Colors.redAccent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
      ),
      child: PressableScale(
        onTap: () {
          notificationService.markAsRead(notification.id);
          notificationService.handleNavigation(notification.data);
        },
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: !notification.isRead
                  ? accent.withOpacity(0.35)
                  : (isDark
                      ? Colors.white.withOpacity(0.06)
                      : Colors.grey.shade100),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(isDark ? 0.16 : 0.03),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: accent.withOpacity(isDark ? 0.2 : 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  _getIconForNotification(notification.data),
                  color: accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            notification.title,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: notification.isRead
                                  ? FontWeight.w600
                                  : FontWeight.bold,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                        if (!notification.isRead)
                          Container(
                            width: 8,
                            height: 8,
                            margin: const EdgeInsets.only(left: 6),
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      notification.body,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.35,
                        color: isDark ? Colors.white70 : Colors.grey[700],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: (isLocal ? Colors.teal : Colors.indigo)
                                .withOpacity(0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            isLocal ? 'Local Alert' : 'Push',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isLocal ? Colors.teal : Colors.indigo,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _formatDate(notification.timestamp),
                          style: TextStyle(
                            fontSize: 11.5,
                            color:
                                isDark ? Colors.white54 : Colors.grey[500],
                          ),
                        ),
                      ],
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

  Widget _buildEmptyState(bool isDark) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      children: [
        const SizedBox(height: 100),
        Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.primary.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.notifications_none_rounded,
                  size: 72,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'No notifications yet',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Push notifications and local loan, invoice,\nand daily budget reminders will appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  color: isDark ? Colors.white60 : Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Color _getAccentColor(NotificationModel n) {
    final type = n.data['type']?.toString();
    final target = n.data['target_screen']?.toString();
    if (type == 'loan_reminder' || type == 'loan_confirm' || target == 'view_loan') {
      return Colors.orange.shade700;
    }
    if (type == 'invoice_reminder' || type == 'invoice_confirm' || target == 'invoice_list') {
      return Colors.blue.shade600;
    }
    if (type == 'daily_reminder') return Colors.teal;
    if (target == 'premium') return Colors.amber.shade700;
    return AppColors.primary;
  }

  IconData _getIconForNotification(Map<String, dynamic> data) {
    final target = data['target_screen'] as String?;
    final type = data['type'] as String?;
    if (type == 'daily_reminder') return Icons.edit_calendar_rounded;
    switch (target) {
      case 'invoice_list':
      case 'view_invoice':
        return Icons.receipt_long_rounded;
      case 'quotation_list':
      case 'view_quotation':
        return Icons.description_outlined;
      case 'loan_list':
      case 'view_loan':
        return Icons.handshake_rounded;
      case 'group_split_list':
        return Icons.groups_rounded;
      case 'premium':
        return Icons.workspace_premium_rounded;
      case 'business_home':
        return Icons.storefront_rounded;
      default:
        return Icons.notifications_active_rounded;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else {
      return DateFormat('MMM d, h:mm a').format(date);
    }
  }

  void _showClearAllConfirm(BuildContext context, NotificationService service) {
    Get.dialog(
      AlertDialog(
        title: const Text('Clear all notifications?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              service.clearAll();
              Get.back();
            },
            child: const Text('Clear', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
