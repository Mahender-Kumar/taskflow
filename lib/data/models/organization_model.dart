import '../../domain/entities/organization.dart';

class OrganizationModel {
  const OrganizationModel({required this.id, required this.name, required this.createdAt});

  factory OrganizationModel.fromJson(Map<String, dynamic> json) {
    return OrganizationModel(
      id: json['id'] as String,
      name: json['name'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  final String id;
  final String name;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'created_at': createdAt.toIso8601String(),
      };

  Organization toEntity() => Organization(id: id, name: name, createdAt: createdAt);
}
