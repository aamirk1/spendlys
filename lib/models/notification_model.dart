class NotificationModel {
  final String id;
  final String title;
  final String body;
  final DateTime timestamp;
  final Map<String, dynamic> data;
  final String source; // 'push' or 'local'
  bool isRead;

  NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.timestamp,
    required this.data,
    this.source = 'push',
    this.isRead = false,
  });

  bool get isLocal => source == 'local';

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'timestamp': timestamp.toIso8601String(),
      'data': data,
      'source': source,
      'isRead': isRead,
    };
  }

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    final dataMap = Map<String, dynamic>.from(json['data'] ?? {});
    final inferredSource = json['source']?.toString() ??
        dataMap['source']?.toString() ??
        ((dataMap['type'] == 'loan_confirm' ||
                dataMap['type'] == 'loan_reminder' ||
                dataMap['type'] == 'invoice_confirm' ||
                dataMap['type'] == 'invoice_reminder' ||
                dataMap['type'] == 'daily_reminder')
            ? 'local'
            : 'push');

    return NotificationModel(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? 'Notification',
      body: json['body']?.toString() ?? '',
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
          DateTime.now(),
      data: dataMap,
      source: inferredSource,
      isRead: json['isRead'] == true,
    );
  }
}
