import '../../domain/entities/project.dart';

class ProjectModel {
  const ProjectModel({
    required this.id,
    required this.orgId,
    required this.name,
    required this.description,
    required this.taskCount,
    required this.status,
    required this.createdAt,
  });

  factory ProjectModel.fromJson(Map<String, dynamic> json) {
    return ProjectModel(
      id: json['id'] as String,
      orgId: json['org_id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      taskCount: json['task_count'] as int,
      status: json['status'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  factory ProjectModel.fromEntity(Project project) {
    return ProjectModel(
      id: project.id,
      orgId: project.orgId,
      name: project.name,
      description: project.description,
      taskCount: project.taskCount,
      status: project.status,
      createdAt: project.createdAt,
    );
  }

  final String id;
  final String orgId;
  final String name;
  final String description;
  final int taskCount;
  final String status;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'org_id': orgId,
        'name': name,
        'description': description,
        'task_count': taskCount,
        'status': status,
        'created_at': createdAt.toIso8601String(),
      };

  Project toEntity() => Project(
        id: id,
        orgId: orgId,
        name: name,
        description: description,
        taskCount: taskCount,
        status: status,
        createdAt: createdAt,
      );
}
