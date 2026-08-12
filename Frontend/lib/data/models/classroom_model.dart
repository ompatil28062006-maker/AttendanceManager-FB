class ClassroomModel {
  final String id;
  final String name;
  final String? createdBy;
  final DateTime createdAt;
  final int totalStudentsCount;
  final DateTime? lastSessionDate;

  ClassroomModel({
    required this.id,
    required this.name,
    this.createdBy,
    required this.createdAt,
    this.totalStudentsCount = 0,
    this.lastSessionDate,
  });

  factory ClassroomModel.fromJson(Map<String, dynamic> json) {
    return ClassroomModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Unnamed Classroom',
      createdBy: json['created_by']?.toString(),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'].toString())
          : DateTime.now(),
      totalStudentsCount: (json['total_students_count'] as num?)?.toInt() ?? 0,
      lastSessionDate: json['last_session_date'] != null
          ? DateTime.parse(json['last_session_date'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      if (createdBy != null) 'created_by': createdBy,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
