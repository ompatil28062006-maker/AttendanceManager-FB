import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../core/constants.dart';

class BackendParseDetailsResponse {
  final bool success;
  final int totalStudentsParsed;
  final String? message;
  final String? error;
  final String? errorCode;
  final List<String> conflictingPrns;

  BackendParseDetailsResponse({
    required this.success,
    required this.totalStudentsParsed,
    this.message,
    this.error,
    this.errorCode,
    this.conflictingPrns = const [],
  });

  factory BackendParseDetailsResponse.fromJson(Map<String, dynamic> json) {
    List<String> conflicts = [];
    if (json['conflicting_prns'] is List) {
      conflicts = (json['conflicting_prns'] as List).map((e) => e.toString()).toList();
    }
    return BackendParseDetailsResponse(
      success: json['success'] == true,
      totalStudentsParsed: (json['total_students_parsed'] as num?)?.toInt() ??
                           (json['total_students'] as num?)?.toInt() ??
                           (json['total_records'] as num?)?.toInt() ??
                           (json['rows_inserted'] as num?)?.toInt() ?? 0,
      message: json['message']?.toString(),
      error: json['error']?.toString() ?? json['message']?.toString(),
      errorCode: json['error_code']?.toString(),
      conflictingPrns: conflicts,
    );
  }
}

class BackendParseAttendanceResponse {
  final bool success;
  final String sessionId;
  final int totalStudentsInPdf;
  final int totalBelow75;
  final int rowsInserted;
  final List<Map<String, dynamic>> students;
  final List<String> unmatchedPrns;
  final String? error;

  BackendParseAttendanceResponse({
    required this.success,
    required this.sessionId,
    required this.totalStudentsInPdf,
    required this.totalBelow75,
    required this.rowsInserted,
    required this.students,
    required this.unmatchedPrns,
    this.error,
  });

  factory BackendParseAttendanceResponse.fromJson(Map<String, dynamic> json) {
    return BackendParseAttendanceResponse(
      success: json['success'] == true,
      sessionId: json['session_id']?.toString() ?? '',
      totalStudentsInPdf: (json['total_students_in_pdf'] as num?)?.toInt() ?? 0,
      totalBelow75: (json['total_below_75'] as num?)?.toInt() ?? 0,
      rowsInserted: (json['rows_inserted'] as num?)?.toInt() ?? 0,
      students: json['students'] != null
          ? List<Map<String, dynamic>>.from(
              (json['students'] as List).map((e) => Map<String, dynamic>.from(e as Map)))
          : [],
      unmatchedPrns: json['unmatched_prns'] != null
          ? List<String>.from(json['unmatched_prns'].map((e) => e.toString()))
          : [],
      error: json['error']?.toString() ?? json['message']?.toString(),
    );
  }
}

class BackendApiService {
  Future<BackendParseDetailsResponse> parseDetails({
    required String classroomId,
    required String storagePath,
    bool forceReassign = false,
  }) async {
    final payload = {
      'classroom_id': classroomId,
      'batch_id': classroomId,
      'storage_path': storagePath,
      'force_reassign': forceReassign,
    };
    debugPrint('[BackendApiService.parseDetails] Payload: ${jsonEncode(payload)}');

    final response = await http.post(
      Uri.parse(AppConstants.parseDetailsEndpoint),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    debugPrint('[BackendApiService.parseDetails] Status: ${response.statusCode}, body: ${response.body}');

    if (response.statusCode >= 200 && response.statusCode < 500) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      return BackendParseDetailsResponse.fromJson(decoded);
    } else {
      throw Exception('Failed to parse details file (${response.statusCode}): ${response.body}');
    }
  }

  Future<BackendParseAttendanceResponse> parseAttendance({
    required String sessionId,
    required String classroomId,
    required String storagePath,
    double threshold = AppConstants.defaultThreshold,
  }) async {
    final payload = {
      'session_id': sessionId,
      'classroom_id': classroomId,
      'batch_id': classroomId,
      'storage_path': storagePath,
      'threshold': threshold,
    };
    debugPrint('[BackendApiService.parseAttendance] Payload: ${jsonEncode(payload)}');

    final response = await http.post(
      Uri.parse(AppConstants.parseAttendanceEndpoint),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    debugPrint('[BackendApiService.parseAttendance] Status: ${response.statusCode}, body: ${response.body}');

    if (response.statusCode >= 200 && response.statusCode < 300) {
      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      return BackendParseAttendanceResponse.fromJson(decoded);
    } else {
      throw Exception('Failed to parse attendance PDF (${response.statusCode}): ${response.body}');
    }
  }
}
