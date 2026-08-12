class ExportRecord {
  final String id;
  final String sessionId;
  final String pdfPath;
  final int totalStudents;
  final int contactedStudents;
  final DateTime createdAt;

  ExportRecord({
    required this.id,
    required this.sessionId,
    required this.pdfPath,
    required this.totalStudents,
    required this.contactedStudents,
    required this.createdAt,
  });

  factory ExportRecord.fromJson(Map<String, dynamic> json) {
    return ExportRecord(
      id: json['id']?.toString() ?? '',
      sessionId: json['session_id']?.toString() ?? '',
      pdfPath: json['pdf_path']?.toString() ?? '',
      totalStudents: (json['total_students'] as num?)?.toInt() ?? 0,
      contactedStudents: (json['contacted_students'] as num?)?.toInt() ?? 0,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'].toString())
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'session_id': sessionId,
      'pdf_path': pdfPath,
      'total_students': totalStudents,
      'contacted_students': contactedStudents,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
