class SessionModel {
  final String id;
  final String? classroomId;
  final String? classroomName;
  final String? createdBy;
  final DateTime sessionDate;
  final DateTime createdAt;
  final String status;
  final int totalFlagged;
  final int totalStudentsInPdf;

  SessionModel({
    required this.id,
    this.classroomId,
    this.classroomName,
    this.createdBy,
    required this.sessionDate,
    required this.createdAt,
    this.status = 'in_progress',
    this.totalFlagged = 0,
    this.totalStudentsInPdf = 0,
  });

  factory SessionModel.fromJson(Map<String, dynamic> json) {
    int pdfTotal = (json['total_students_in_pdf'] as num?)?.toInt() ??
                   (json['total_students'] as num?)?.toInt() ?? 0;

    if (pdfTotal == 0 && json['exports'] != null) {
      if (json['exports'] is List && (json['exports'] as List).isNotEmpty) {
        pdfTotal = ((json['exports'] as List).first['total_students'] as num?)?.toInt() ?? 0;
      } else if (json['exports'] is Map) {
        pdfTotal = (json['exports']['total_students'] as num?)?.toInt() ?? 0;
      }
    }

    return SessionModel(
      id: json['id']?.toString() ?? '',
      classroomId: json['classroom_id']?.toString(),
      classroomName: json['classrooms'] != null && json['classrooms'] is Map
          ? json['classrooms']['name']?.toString()
          : json['classroom_name']?.toString(),
      createdBy: json['created_by']?.toString(),
      sessionDate: json['session_date'] != null
          ? DateTime.parse(json['session_date'].toString())
          : (json['created_at'] != null ? DateTime.parse(json['created_at'].toString()) : DateTime.now()),
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'].toString())
          : DateTime.now(),
      status: json['status']?.toString() ?? 'in_progress',
      totalFlagged: (json['total_flagged'] as num?)?.toInt() ?? 0,
      totalStudentsInPdf: pdfTotal,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (classroomId != null) 'classroom_id': classroomId,
      if (createdBy != null) 'created_by': createdBy,
      'session_date': sessionDate.toIso8601String(),
      'created_at': createdAt.toIso8601String(),
      'status': status,
      'total_students_in_pdf': totalStudentsInPdf,
    };
  }
}
