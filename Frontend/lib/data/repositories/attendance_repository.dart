import 'package:flutter/foundation.dart';
import '../models/classroom_model.dart';
import '../models/session_model.dart';
import '../models/student.dart';
import '../models/export_record.dart';
import '../services/supabase_service.dart';
import '../services/backend_api_service.dart';
import '../services/offline_storage_service.dart';
import '../services/pdf_generator_service.dart';

class PrnConflictException implements Exception {
  final String classroomId;
  final String storagePath;
  final String message;
  final List<String> conflictingPrns;

  PrnConflictException({
    required this.classroomId,
    required this.storagePath,
    required this.message,
    required this.conflictingPrns,
  });

  @override
  String toString() => message;
}

class AttendanceRepository {
  final SupabaseService _supabaseService;
  final BackendApiService _apiService;
  final OfflineStorageService _offlineService;

  AttendanceRepository({
    required SupabaseService supabaseService,
    required BackendApiService apiService,
    required OfflineStorageService offlineService,
  })  : _supabaseService = supabaseService,
        _apiService = apiService,
        _offlineService = offlineService;

  // --- Classroom Operations ---
  Future<ClassroomModel> createClassroomAndUploadDetails({
    required String name,
    required String fileName,
    required Uint8List fileBytes,
    bool forceReassign = false,
    String? existingClassroomId,
    String? existingStoragePath,
  }) async {
    // 1. Create or reuse classroom row in DB
    final classroomId = existingClassroomId ?? await _supabaseService.createClassroom(name);

    // 2. Upload Excel file to storage path if not already uploaded
    String storagePath = existingStoragePath ?? '';
    if (storagePath.isEmpty) {
      final sanitizedName = fileName.trim().replaceAll(RegExp(r'[^\w\.\-]'), '_');
      storagePath = 'details/$classroomId/${DateTime.now().millisecondsSinceEpoch}_$sanitizedName';

      await _supabaseService.uploadFile(
        path: storagePath,
        fileBytes: fileBytes,
        mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      );
    }

    // 3. Call backend /api/parse-details with classroom_id, storage_path and force_reassign flag
    final parseResponse = await _apiService.parseDetails(
      classroomId: classroomId,
      storagePath: storagePath,
      forceReassign: forceReassign,
    );

    if (!parseResponse.success && parseResponse.errorCode == 'PRN_CLASSROOM_CONFLICT') {
      throw PrnConflictException(
        classroomId: classroomId,
        storagePath: storagePath,
        message: parseResponse.message ?? 'PRN Conflict Detected',
        conflictingPrns: parseResponse.conflictingPrns,
      );
    }

    return ClassroomModel(
      id: classroomId,
      name: name,
      createdAt: DateTime.now(),
      totalStudentsCount: parseResponse.totalStudentsParsed,
    );
  }

  Future<List<ClassroomModel>> fetchClassrooms() async {
    final rows = await _supabaseService.fetchClassrooms();
    return rows.map((r) => ClassroomModel.fromJson(r)).toList();
  }

  Future<void> deleteClassroom(String classroomId) async {
    await _supabaseService.deleteClassroom(classroomId);
  }

  // --- Session Operations ---
  Future<List<SessionModel>> fetchSessionsForClassroom(String classroomId) async {
    final rows = await _supabaseService.fetchSessionsForClassroom(classroomId);
    return rows.map((r) => SessionModel.fromJson(r)).toList();
  }

  Future<BackendParseAttendanceResponse> createSessionAndProcessAttendance({
    required String classroomId,
    required DateTime sessionDate,
    required String fileName,
    required Uint8List fileBytes,
    double threshold = 75.0,
  }) async {
    // 1. Create real session row in Supabase database FIRST with classroomId & sessionDate
    final sessionId = await _supabaseService.createSession(
      classroomId: classroomId,
      sessionDate: sessionDate,
      status: 'in_progress',
    );

    // 2. Build storage path using real DB session ID
    final sanitizedName = fileName.replaceAll(RegExp(r'[^\w\.\-]'), '_');
    final storagePath = 'session-temp/$sessionId/${DateTime.now().millisecondsSinceEpoch}_$sanitizedName';

    // 3. Upload binary file to Supabase Storage
    await _supabaseService.uploadFile(
      path: storagePath,
      fileBytes: fileBytes,
      mimeType: 'application/pdf',
    );

    // 4. Call live Vercel backend with session_id, classroom_id, storage_path, threshold
    // The backend handles initial persistence of session_students using Service Role Key
    final response = await _apiService.parseAttendance(
      sessionId: sessionId,
      classroomId: classroomId,
      storagePath: storagePath,
      threshold: threshold,
    );

    debugPrint('[AttendanceRepository.createSessionAndProcessAttendance] Backend parseAttendance finished: success=${response.success}, rowsInserted=${response.rowsInserted}');

    return response;
  }

  // --- Remark Operations ---
  Future<void> submitRemark({
    required String sessionId,
    required String prn,
    required String remark,
  }) async {
    final now = DateTime.now();
    try {
      await _supabaseService.updateStudentRemark(
        sessionId: sessionId,
        prn: prn,
        remark: remark,
        calledAt: now,
      );
    } catch (e) {
      await _offlineService.savePendingRemark(
        PendingRemark(
          sessionId: sessionId,
          prn: prn,
          remark: remark,
          calledAtIso: now.toIso8601String(),
        ),
      );
      rethrow;
    }
  }

  Future<int> syncOfflineRemarks() async {
    final pendingList = _offlineService.getPendingRemarks();
    int syncedCount = 0;

    for (final pending in pendingList) {
      try {
        await _supabaseService.updateStudentRemark(
          sessionId: pending.sessionId,
          prn: pending.prn,
          remark: pending.remark,
          calledAt: DateTime.parse(pending.calledAtIso),
        );
        await _offlineService.removePendingRemark(pending.sessionId, pending.prn);
        syncedCount++;
      } catch (_) {}
    }
    return syncedCount;
  }

  // --- Completion & Export Operations ---
  Future<Uint8List> exportAndCompleteSession({
    required String batchId,
    required String sessionId,
    required List<Student> students,
    required String originalPdfFileName,
    int? totalInPdf,
  }) async {
    final pdfBytes = await PdfGeneratorService.generateSessionReportPdf(
      batchId: batchId,
      sessionId: sessionId,
      students: students,
    );

    final pdfStoragePath = 'session-results/$sessionId/result.pdf';

    // Upload result PDF
    await _supabaseService.uploadFile(
      path: pdfStoragePath,
      fileBytes: pdfBytes,
      mimeType: 'application/pdf',
    );

    final contactedCount = students.where((s) => s.status == 'done').length;
    final effectiveTotal = (totalInPdf != null && totalInPdf > 0) ? totalInPdf : students.length;

    // Create export row in DB
    await _supabaseService.createExportRecord(
      sessionId: sessionId,
      pdfPath: pdfStoragePath,
      totalStudents: effectiveTotal,
      contactedStudents: contactedCount,
    );

    // Update session status to completed
    await _supabaseService.completeSession(sessionId);

    // Delete temp attendance PDF from session-temp
    try {
      final tempPath = 'session-temp/$sessionId/$originalPdfFileName';
      await _supabaseService.deleteStorageFile(tempPath);
    } catch (_) {}

    return pdfBytes;
  }

  Future<List<ExportRecord>> getExportHistory() async {
    final rows = await _supabaseService.fetchExportHistory();
    return rows.map((r) => ExportRecord.fromJson(r)).toList();
  }

  Future<String> getSignedUrlForExport(String pdfPath) async {
    return await _supabaseService.getSignedUrl(pdfPath);
  }

  Future<void> deleteSession(String sessionId) async {
    await _supabaseService.deleteSession(sessionId);
  }

  Future<List<Student>> fetchStudentsForSession(String sessionId) async {
    return await _supabaseService.fetchStudentsForSession(sessionId);
  }
}
