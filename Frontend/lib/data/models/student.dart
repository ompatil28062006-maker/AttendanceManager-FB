class SubjectDetail {
  final int total;
  final int attended;
  final double percent;

  SubjectDetail({
    required this.total,
    required this.attended,
    required this.percent,
  });

  factory SubjectDetail.fromJson(Map<String, dynamic> json) {
    return SubjectDetail(
      total: (json['total'] as num?)?.toInt() ?? 0,
      attended: (json['attended'] as num?)?.toInt() ?? 0,
      percent: (json['percent'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'total': total,
      'attended': attended,
      'percent': percent,
    };
  }
}

class Student {
  final String prn;
  final String name;
  final String? studentPhone;
  final String? fatherPhone;
  final double overallPercent;
  final int overallAttended;
  final int overallTotal;
  final Map<String, SubjectDetail> subjectBreakdown;
  final String status; // 'pending' or 'done'
  final String? remark;
  final DateTime? calledAt;
  final String? dbId; // Primary Key UUID in session_students if existing

  Student({
    required this.prn,
    required this.name,
    this.studentPhone,
    this.fatherPhone,
    required this.overallPercent,
    required this.overallAttended,
    required this.overallTotal,
    required this.subjectBreakdown,
    this.status = 'pending',
    this.remark,
    this.calledAt,
    this.dbId,
  });

  factory Student.fromJson(Map<String, dynamic> json) {
    Map<String, SubjectDetail> breakdown = {};
    if (json['subject_breakdown'] is Map) {
      (json['subject_breakdown'] as Map).forEach((key, value) {
        if (value is Map<String, dynamic>) {
          breakdown[key.toString()] = SubjectDetail.fromJson(value);
        } else if (value is Map) {
          breakdown[key.toString()] = SubjectDetail.fromJson(Map<String, dynamic>.from(value));
        }
      });
    }

    final extractedPrn = json['prn']?.toString() ??
        json['PRN']?.toString() ??
        json['roll_no']?.toString() ??
        json['rollNo']?.toString() ??
        '';

    final extractedName = json['name']?.toString() ??
        json['student_name']?.toString() ??
        json['full_name']?.toString() ??
        json['studentName']?.toString() ??
        json['Name']?.toString() ??
        json['Student Name']?.toString() ??
        json['Student_Name']?.toString() ??
        (extractedPrn.isNotEmpty ? 'Student $extractedPrn' : 'Unknown Student');

    final extractedStudentPhone = json['student_phone']?.toString() ??
        json['phone']?.toString() ??
        json['student_mobile']?.toString() ??
        json['mobile']?.toString() ??
        json['contact']?.toString() ??
        json['studentPhone']?.toString() ??
        json['Student Phone']?.toString() ??
        json['Student_Phone']?.toString() ??
        json['phone_number']?.toString();

    final extractedFatherPhone = json['father_phone']?.toString() ??
        json['parent_phone']?.toString() ??
        json['guardian_phone']?.toString() ??
        json['father_mobile']?.toString() ??
        json['parent_mobile']?.toString() ??
        json['fatherPhone']?.toString() ??
        json['Father Phone']?.toString() ??
        json['Father_Phone']?.toString() ??
        json['parent_contact']?.toString();

    return Student(
      dbId: json['id']?.toString(),
      prn: extractedPrn,
      name: extractedName,
      studentPhone: extractedStudentPhone != null && extractedStudentPhone.trim().isNotEmpty ? extractedStudentPhone.trim() : null,
      fatherPhone: extractedFatherPhone != null && extractedFatherPhone.trim().isNotEmpty ? extractedFatherPhone.trim() : null,
      overallPercent: (json['overall_percent'] as num?)?.toDouble() ??
          (json['overallPercent'] as num?)?.toDouble() ??
          (json['percent'] as num?)?.toDouble() ??
          0.0,
      overallAttended: (json['overall_attended'] as num?)?.toInt() ??
          (json['overallAttended'] as num?)?.toInt() ??
          (json['attended'] as num?)?.toInt() ??
          0,
      overallTotal: (json['overall_total'] as num?)?.toInt() ??
          (json['overallTotal'] as num?)?.toInt() ??
          (json['total'] as num?)?.toInt() ??
          0,
      subjectBreakdown: breakdown,
      status: json['status']?.toString() ?? 'pending',
      remark: json['remark']?.toString(),
      calledAt: json['called_at'] != null ? DateTime.tryParse(json['called_at'].toString()) : null,
    );
  }

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> map = {
      'prn': prn,
      'name': name,
      'student_phone': studentPhone,
      'father_phone': fatherPhone,
      'overall_percent': overallPercent,
      'overall_attended': overallAttended,
      'overall_total': overallTotal,
      'subject_breakdown': subjectBreakdown.map((k, v) => MapEntry(k, v.toJson())),
      'status': status,
      'remark': remark,
      'called_at': calledAt?.toIso8601String(),
    };
    if (dbId != null) {
      map['id'] = dbId;
    }
    return map;
  }

  Student copyWith({
    String? prn,
    String? name,
    String? studentPhone,
    String? fatherPhone,
    double? overallPercent,
    int? overallAttended,
    int? overallTotal,
    Map<String, SubjectDetail>? subjectBreakdown,
    String? status,
    String? remark,
    DateTime? calledAt,
    String? dbId,
  }) {
    return Student(
      prn: prn ?? this.prn,
      name: name ?? this.name,
      studentPhone: studentPhone ?? this.studentPhone,
      fatherPhone: fatherPhone ?? this.fatherPhone,
      overallPercent: overallPercent ?? this.overallPercent,
      overallAttended: overallAttended ?? this.overallAttended,
      overallTotal: overallTotal ?? this.overallTotal,
      subjectBreakdown: subjectBreakdown ?? this.subjectBreakdown,
      status: status ?? this.status,
      remark: remark ?? this.remark,
      calledAt: calledAt ?? this.calledAt,
      dbId: dbId ?? this.dbId,
    );
  }
}
