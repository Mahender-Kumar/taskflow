import '../../domain/entities/app_notification.dart';

class NotificationModel {
  const NotificationModel({
    required this.id,
    required this.userId,
    required this.type,
    required this.taskId,
    required this.message,
    required this.read,
    required this.createdAt,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      type: json['type'] as String,
      taskId: json['task_id'] as String?,
      message: json['message'] as String,
      read: json['read'] as bool,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  final String id;
  final String userId;
  final String type;
  final String? taskId;
  final String message;
  final bool read;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'type': type,
        'task_id': taskId,
        'message': message,
        'read': read,
        'created_at': createdAt.toIso8601String(),
      };

  AppNotification toEntity() => AppNotification(
        id: id,
        userId: userId,
        type: type,
        taskId: taskId,
        message: message,
        read: read,
        createdAt: createdAt,
      );
}
