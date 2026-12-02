import 'dart:convert';
import 'dart:io';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:spendly/controllers/loan_controller.dart';
import 'package:spendly/core/services/api_service.dart';
import 'package:spendly/features/auth/data/models/my_user_model.dart';
import 'package:spendly/models/loan_modal.dart';
import 'package:spendly/models/notification_model.dart';
import 'package:spendly/res/routes/routes_name.dart';
import 'package:spendly/services/auth_service.dart';
import 'package:uuid/uuid.dart';

class NotificationService extends GetxService {
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  final _storage = GetStorage();
  final String _storageKey = 'saved_notifications';
  final String _scheduledKey = 'scheduled_local_notifications';

  final RxList<NotificationModel> notifications = <NotificationModel>[].obs;

  int get unreadCount => notifications.where((n) => !n.isRead).length;
  int get pushCount => notifications.where((n) => n.source == 'push').length;
  int get localCount => notifications.where((n) => n.source == 'local').length;

  Future<NotificationService> init() async {
    _loadNotifications();
    await syncDueLocalNotifications();
    await _initializeLocalNotifications();
    await _requestPermissions();
    _configureFCM();
    return this;
  }

  void _loadNotifications() {
    final List<dynamic>? stored = _storage.read<List<dynamic>>(_storageKey);
    if (stored != null) {
      notifications.assignAll(
        stored
            .whereType<Map>()
            .map((e) => NotificationModel.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
      );
    }
  }

  Future<void> _persistNotifications() async {
    await _storage.write(
      _storageKey,
      notifications.map((e) => e.toJson()).toList(),
    );
  }

  Future<void> saveNotification(NotificationModel notification) async {
    final alreadyExists = notifications.any((n) => n.id == notification.id);
    if (alreadyExists) return;
    notifications.insert(0, notification);
    await _persistNotifications();
  }

  Future<void> recordLocalNotification({
    required String title,
    required String body,
    Map<String, dynamic>? data,
    String? dedupeKey,
    DateTime? timestamp,
  }) async {
    final payloadData = <String, dynamic>{
      ...?data,
      'source': 'local',
      if (dedupeKey != null) 'dedupeKey': dedupeKey,
    };

    if (dedupeKey != null &&
        notifications.any((n) => n.data['dedupeKey'] == dedupeKey)) {
      return;
    }

    final model = NotificationModel(
      id: dedupeKey ?? const Uuid().v4(),
      title: title,
      body: body,
      timestamp: timestamp ?? DateTime.now(),
      data: payloadData,
      source: 'local',
    );
    await saveNotification(model);
  }

  Future<void> recordScheduledLocalNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledTime,
    Map<String, dynamic>? data,
  }) async {
    final list = List<Map<String, dynamic>>.from(
      (_storage.read<List<dynamic>>(_scheduledKey) ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e)),
    );
    list.removeWhere((item) => item['id'] == id);
    list.add({
      'id': id,
      'title': title,
      'body': body,
      'scheduledTime': scheduledTime.toIso8601String(),
      'data': {
        ...?data,
        'source': 'local',
      },
    });
    await _storage.write(_scheduledKey, list);
  }

  Future<void> removeScheduledLocalNotificationsByIds(List<int> ids) async {
    if (ids.isEmpty) return;
    final idSet = ids.toSet();
    final list = List<Map<String, dynamic>>.from(
      (_storage.read<List<dynamic>>(_scheduledKey) ?? [])
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e)),
    );
    list.removeWhere((item) => idSet.contains(item['id']));
    await _storage.write(_scheduledKey, list);
  }

  /// Promotes any scheduled local reminders whose fire time has passed into
  /// the main notifications feed, and refreshes from storage.
  Future<void> syncDueLocalNotifications() async {
    _loadNotifications();
    final raw = _storage.read<List<dynamic>>(_scheduledKey);
    if (raw == null || raw.isEmpty) return;

    final now = DateTime.now();
    final remaining = <Map<String, dynamic>>[];
    bool changed = false;

    for (final entry in raw) {
      if (entry is! Map) continue;
      final map = Map<String, dynamic>.from(entry);
      final fireAt =
          DateTime.tryParse(map['scheduledTime']?.toString() ?? '');
      if (fireAt != null && !fireAt.isAfter(now)) {
        final dedupeKey = 'sched_${map['id']}_${fireAt.toIso8601String()}';
        await recordLocalNotification(
          title: map['title']?.toString() ?? 'Reminder',
          body: map['body']?.toString() ?? '',
          data: Map<String, dynamic>.from(map['data'] ?? {}),
          dedupeKey: dedupeKey,
          timestamp: fireAt,
        );
        changed = true;
      } else {
        remaining.add(map);
      }
    }

    if (changed) {
      notifications.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      await _persistNotifications();
      await _storage.write(_scheduledKey, remaining);
    }
  }

  /// Returns upcoming scheduled local notifications (from storage + OS plugin).
  Future<List<Map<String, dynamic>>> getUpcomingLocalReminders() async {
    final now = DateTime.now();
    final stored = (_storage.read<List<dynamic>>(_scheduledKey) ?? [])
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .where((e) {
      final dt = DateTime.tryParse(e['scheduledTime']?.toString() ?? '');
      return dt != null && dt.isAfter(now);
    }).toList();

    stored.sort((a, b) {
      final da = DateTime.tryParse(a['scheduledTime']?.toString() ?? '') ?? now;
      final db = DateTime.tryParse(b['scheduledTime']?.toString() ?? '') ?? now;
      return da.compareTo(db);
    });

    if (stored.isNotEmpty) return stored;

    try {
      final pending = await _localNotifications.pendingNotificationRequests();
      return pending
          .map((p) => {
                'id': p.id,
                'title': p.title ?? 'Reminder',
                'body': p.body ?? '',
                'scheduledTime': null,
                'data': p.payload != null ? _safeDecode(p.payload!) : {},
              })
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Map<String, dynamic> _safeDecode(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return {};
  }

  void markAsRead(String id) {
    final index = notifications.indexWhere((n) => n.id == id);
    if (index != -1 && !notifications[index].isRead) {
      notifications[index].isRead = true;
      notifications.refresh();
      _persistNotifications();
    }
  }

  void markAllAsRead() {
    bool updated = false;
    for (final n in notifications) {
      if (!n.isRead) {
        n.isRead = true;
        updated = true;
      }
    }
    if (updated) {
      notifications.refresh();
      _persistNotifications();
    }
  }

  void deleteNotification(String id) {
    notifications.removeWhere((n) => n.id == id);
    _persistNotifications();
  }

  void clearAll() {
    notifications.clear();
    _storage.remove(_storageKey);
  }

  Future<void> _initializeLocalNotifications() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings();

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _localNotifications.initialize(
      settings,
      onDidReceiveNotificationResponse: (NotificationResponse response) {
        if (response.payload != null) {
          try {
            final Map<String, dynamic> data = jsonDecode(response.payload!);
            handleNavigation(data);
          } catch (e) {
            debugPrint("Error parsing payload: $e");
          }
        }
      },
    );

    if (Platform.isAndroid) {
      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'high_importance_channel',
        'High Importance Notifications',
        description: 'This channel is used for important notifications.',
        importance: Importance.max,
      );

      await _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.createNotificationChannel(channel);
    }
  }

  Future<void> _requestPermissions() async {
    await _fcm.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
  }

  void _configureFCM() {
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      debugPrint("Received foreground message: ${message.notification?.title}");
      _processIncomingMessage(message);
      _showLocalNotification(message);
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      debugPrint("App opened via notification: ${message.data}");
      _processIncomingMessage(message);
      handleNavigation(message.data);
    });

    // Check for initial message (if app was terminated)
    _fcm.getInitialMessage().then((message) {
      if (message != null) {
        _processIncomingMessage(message);
        handleNavigation(message.data);
      }
    });
  }

  void _processIncomingMessage(RemoteMessage message) {
    final title =
        message.notification?.title ?? message.data['title']?.toString();
    final body = message.notification?.body ?? message.data['body']?.toString();
    if (title != null || body != null) {
      final msgId = message.messageId;
      if (msgId != null &&
          notifications.any((n) =>
              n.id == msgId || n.data['messageId'] == msgId)) {
        return;
      }
      final notification = NotificationModel(
        id: msgId ?? const Uuid().v4(),
        title: title ?? 'Notification',
        body: body ?? '',
        timestamp: DateTime.now(),
        data: {
          ...message.data,
          if (msgId != null) 'messageId': msgId,
          'source': 'push',
        },
        source: 'push',
      );
      saveNotification(notification);
    }
  }

  void handleNavigation(Map<String, dynamic> data) {
    final target = data['target_screen'];
    debugPrint("Navigating to target: $target");

    switch (target) {
      case 'home':
        Get.offAllNamed(RoutesName.homeView);
        break;
      case 'group_split_list':
        Get.toNamed(RoutesName.groupSplitList);
        break;
      case 'invoice_list':
        Get.toNamed(RoutesName.invoiceList);
        break;
      case 'view_invoice':
        if (data.containsKey('invoice_id')) {
          _fetchAndNavigate(
            endpoint: '/business/invoices/${data['invoice_id']}',
            routeName: RoutesName.viewInvoice,
            argKey: 'invoice',
            isMapDirect: true,
          );
        } else {
          Get.toNamed(RoutesName.invoiceList);
        }
        break;
      case 'quotation_list':
        Get.toNamed(RoutesName.quotationList);
        break;
      case 'view_quotation':
        if (data.containsKey('quotation_id')) {
          _fetchAndNavigate(
            endpoint: '/business/quotations/${data['quotation_id']}',
            routeName: RoutesName.viewQuotation,
            isMapDirect: true,
          );
        } else {
          Get.toNamed(RoutesName.quotationList);
        }
        break;
      case 'loan_list':
        Get.offAllNamed(RoutesName.homeView, arguments: {'index': 2});
        break;
      case 'view_loan':
        if (data.containsKey('loan_id')) {
          _fetchAndNavigate(
            endpoint: '/business/loans/${data['loan_id']}',
            routeName: RoutesName.viewLoan,
            isLoan: true,
          );
        } else {
          Get.offAllNamed(RoutesName.homeView, arguments: {'index': 2});
        }
        break;
      case 'premium':
        Get.toNamed(RoutesName.premiumView);
        break;
      case 'business_home':
        Get.toNamed(RoutesName.businessHome);
        break;
      default:
        Get.toNamed(RoutesName.notificationsScreen);
        break;
    }
  }

  Future<void> _fetchAndNavigate({
    required String endpoint,
    required String routeName,
    bool isMapDirect = false,
    bool isLoan = false,
    String? argKey,
  }) async {
    final userId = Get.find<AuthService>().currentUserId;
    if (userId == null) return;

    Get.dialog(
      const Center(child: CircularProgressIndicator(color: Colors.teal)),
      barrierDismissible: false,
    );

    try {
      final response =
          await ApiService.get(endpoint, headers: {'x-user-id': userId});
      Get.back();

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (isLoan) {
          final loanController = Get.isRegistered<LoanController>()
              ? Get.find<LoanController>()
              : Get.put(LoanController());

          final loan = Loan.fromMap(data, data['id'] ?? '');
          final myUser = MyUser.fromStorage();

          Get.toNamed(routeName, arguments: {
            'loan': loan,
            'controller': loanController,
            'myUser': myUser,
          });
        } else if (isMapDirect) {
          Get.toNamed(routeName, arguments: data);
        } else {
          Get.toNamed(routeName, arguments: {argKey ?? 'data': data});
        }
      } else {
        Get.snackbar("Error", "Failed to fetch details");
      }
    } catch (e) {
      Get.back();
      debugPrint("Fetch error: $e");
      Get.snackbar("Error", "An error occurred while fetching details");
    }
  }

  Future<void> _showLocalNotification(RemoteMessage message) async {
    final RemoteNotification? notification = message.notification;
    final title =
        notification?.title ?? message.data['title']?.toString();
    final body = notification?.body ?? message.data['body']?.toString();

    if (title != null || body != null) {
      await _localNotifications.show(
        notification?.hashCode ?? message.hashCode,
        title,
        body,
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'high_importance_channel',
            'High Importance Notifications',
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: jsonEncode(message.data),
      );
    }
  }

  Future<String?> getToken() async {
    return await _fcm.getToken();
  }
}
