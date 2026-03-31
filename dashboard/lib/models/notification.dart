enum NotificationType {
  newOrder,
  newReview,
  pendingOrder,
  readyOrder,
  stockAlert,
  revenueGoal,
}

enum NotificationPriority {
  high,
  medium,
  low,
}

class AppNotification {
  final String id;
  final NotificationType type;
  final String title;
  final String message;
  final DateTime timestamp;
  final bool isRead;
  final String? relatedId;
  final NotificationPriority priority;

  AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.message,
    required this.timestamp,
    this.isRead = false,
    this.relatedId,
    this.priority = NotificationPriority.medium,
  });

  factory AppNotification.fromMap(String id, Map<String, dynamic> data) {
    return AppNotification(
      id: id,
      type: NotificationType.values.firstWhere(
        (e) => e.name == data['type'],
        orElse: () => NotificationType.newOrder,
      ),
      title: data['title'] ?? '',
      message: data['message'] ?? '',
      timestamp: data['timestamp'] != null 
          ? (data['timestamp'] is String 
              ? DateTime.parse(data['timestamp']) 
              : (data['timestamp'] is DateTime ? data['timestamp'] : DateTime.now()))
          : DateTime.now(),
      isRead: data['isRead'] ?? false,
      relatedId: data['relatedId'],
      priority: NotificationPriority.values.firstWhere(
        (e) => e.name == data['priority'],
        orElse: () => NotificationPriority.medium,
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type.name,
      'title': title,
      'message': message,
      'timestamp': timestamp.toIso8601String(),
      'isRead': isRead,
      'relatedId': relatedId,
      'priority': priority.name,
    };
  }

  AppNotification copyWith({
    String? id,
    NotificationType? type,
    String? title,
    String? message,
    DateTime? timestamp,
    bool? isRead,
    String? relatedId,
    NotificationPriority? priority,
  }) {
    return AppNotification(
      id: id ?? this.id,
      type: type ?? this.type,
      title: title ?? this.title,
      message: message ?? this.message,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
      relatedId: relatedId ?? this.relatedId,
      priority: priority ?? this.priority,
    );
  }
}
