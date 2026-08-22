/// One queued mutation made while the app was in simulated offline mode
/// (Task 08 bonus). `type` is one of `update_status`, `update_priority`, or
/// `set_assignee` — the small set of task mutations this app allows while
/// offline; `payload` holds whatever that operation needs.
class PendingOpModel {
  const PendingOpModel({
    required this.id,
    required this.type,
    required this.taskId,
    required this.payload,
    required this.queuedAt,
  });

  factory PendingOpModel.fromJson(Map<String, dynamic> json) {
    return PendingOpModel(
      id: json['id'] as String,
      type: json['type'] as String,
      taskId: json['task_id'] as String,
      payload: Map<String, dynamic>.from(json['payload'] as Map),
      queuedAt: DateTime.parse(json['queued_at'] as String),
    );
  }

  final String id;
  final String type;
  final String taskId;
  final Map<String, dynamic> payload;
  final DateTime queuedAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'task_id': taskId,
        'payload': payload,
        'queued_at': queuedAt.toIso8601String(),
      };
}
