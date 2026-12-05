import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:spendly/models/myuser.dart';
import 'package:spendly/res/routes/routes_name.dart';
import 'package:spendly/core/services/notification_service.dart';
import 'package:spendly/widgets/voice_assistant_sheet.dart';
import 'pressable_scale.dart';

class HomeAppBar extends StatelessWidget {
  final MyUser myUser;
  final VoidCallback? onShowGuide;
  final VoidCallback? onVoiceTap;

  const HomeAppBar({
    super.key,
    required this.myUser,
    this.onShowGuide,
    this.onVoiceTap,
  });

  String getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'good_morning'.tr;
    } else if (hour < 17) {
      return 'good_afternoon'.tr;
    } else if (hour < 21) {
      return 'good_evening'.tr;
    } else {
      return 'good_night'.tr;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final buttonBg = isDark ? Theme.of(context).cardColor : Colors.white;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            children: [
              PressableScale(
                onTap: () =>
                    Get.toNamed(RoutesName.profileView, arguments: myUser),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.indigo.shade500,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.indigo.withOpacity(0.2),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    (myUser.name.isNotEmpty)
                        ? myUser.name[0].toUpperCase()
                        : "?",
                    style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      getGreeting(),
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      myUser.name.isNotEmpty ? myUser.name : 'guest_user'.tr,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Theme.of(context).textTheme.titleLarge?.color,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      DateFormat('EEEE, d MMM').format(DateTime.now()),
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey.shade400,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Tooltip(
              message: 'Voice Assistant',
              child: PressableScale(
                onTap: onVoiceTap ?? () => VoiceAssistantSheet.show(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: buttonBg,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: const Icon(
                    Icons.mic_rounded,
                    color: Color(0xFF5F33E1),
                    size: 22,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (onShowGuide != null) ...[
              Tooltip(
                message: 'Screen Guide',
                child: PressableScale(
                  onTap: onShowGuide!,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: buttonBg,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        )
                      ],
                    ),
                    child: Icon(
                      Icons.help_outline_rounded,
                      color: Colors.indigo.shade500,
                      size: 22,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            PressableScale(
              onTap: () => Get.toNamed(RoutesName.notificationsScreen),
              child: Stack(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: buttonBg,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        )
                      ],
                    ),
                    child: Icon(Icons.notifications_none_rounded,
                        color: isDark ? Colors.white70 : Colors.grey.shade800,
                        size: 24),
                  ),
                  Positioned(
                    right: 2,
                    top: 2,
                    child: Obx(() {
                      final notificationService =
                          Get.find<NotificationService>();
                      final unreadCount = notificationService.unreadCount;
                      if (unreadCount == 0) return const SizedBox.shrink();
                      return Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                          color: Colors.redAccent,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          "$unreadCount",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 8,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      );
                    }),
                  ),
                ],
              ),
            ),
            // const SizedBox(width: 8),
            // PressableScale(
            //   onTap: () => Get.toNamed(RoutesName.chatListView),
            //   child: Container(
            //     padding: const EdgeInsets.all(8),
            //     decoration: BoxDecoration(
            //       color: buttonBg,
            //       shape: BoxShape.circle,
            //       boxShadow: [
            //         BoxShadow(
            //           color: Colors.black.withOpacity(0.04),
            //           blurRadius: 8,
            //           offset: const Offset(0, 4),
            //         )
            //       ],
            //     ),
            //     child: Icon(CupertinoIcons.chat_bubble_2,
            //         color: Colors.indigo.shade400, size: 24),
            //   ),
            // ),
          ],
        )
      ],
    );
  }
}
