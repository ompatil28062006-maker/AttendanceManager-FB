import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants.dart';
import '../models/student.dart';

class SupabaseService {
  static Future<void> initialize() async {
    await Supabase.initialize(
      url: AppConstants.supabaseUrl,
      // ignore: deprecated_member_use
      anonKey: AppConstants.supabaseAnonKey,
    );
  }

  SupabaseClient get client => Supabase.instance.client;

  User? get currentUser => client.auth.currentUser;
  Session? get currentSession => client.auth.currentSession;
  bool get isAuthenticated => currentUser != null;

  // --- Auth Methods ---
  Future<AuthResponse> signIn({required String email, required String password}) async {
    return await client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<AuthResponse> signUp({required String email, required String password}) async {
    return await client.auth.signUp(
      email: email,
      password: password,
    );
  }

  Future<void> resendConfirmationEmail(String email) async {
    await client.auth.resend(
      type: OtpType.signup,
      email: email,
    );
  }

  Future<void> signOut() async {
    await client.auth.signOut();
  }

  // --- Storage Methods ---
  Future<String> uploadFile({
    required String path,
    required Uint8List fileBytes,
    required String mimeType,
  }) async {
    final session = client.auth.currentSession;
    final user = client.auth.currentUser;

    // Normalize storage path: remove leading slashes and collapse double slashes
    final cleanPath = path.trim().replaceAll(RegExp(r'^/+'), '').replaceAll(RegExp(r'/+'), '/');

    // Runtime Diagnostic Logging
    debugPrint('[SupabaseService.uploadFile] SUPABASE_URL: ${AppConstants.supabaseUrl}');
    debugPrint('[SupabaseService.uploadFile] BUCKET_NAME: "${AppConstants.storageBucket}"');
    debugPrint('[SupabaseService.uploadFile] RAW_PATH: "$path" -> CLEAN_PATH: "$cleanPath"');
    debugPrint('[SupabaseService.uploadFile] FILE_SIZE_BYTES: ${fileBytes.length}');
    debugPrint('[SupabaseService.uploadFile] USER_EMAIL: ${user?.email}');

    // Safeguard: Ensure user is logged in before attempting upload
    if (session == null || user == null) {
      throw const StorageException(
        'No active login session found. Please log in again before uploading files.',
        statusCode: '401',
      );
    }

    final storage = client.storage.from(AppConstants.storageBucket);

    try {
      await storage.uploadBinary(
        cleanPath,
        fileBytes,
        fileOptions: FileOptions(contentType: mimeType, upsert: true),
      );
    } on StorageException catch (e) {
      debugPrint('[SupabaseService.uploadFile] StorageException: statusCode=${e.statusCode}, error=${e.error}, message=${e.message}');
      if (e.statusCode == '404' || e.message.toLowerCase().contains('not found')) {
        throw StorageException(
          'Supabase Storage 404 Not Found: Bucket "${AppConstants.storageBucket}" or path "$cleanPath" was not found on ${AppConstants.supabaseUrl}. (Raw: ${e.message})',
          statusCode: '404',
        );
      }
      rethrow;
    }

    return cleanPath;
  }

  Future<String> getSignedUrl(String path, {int expiresLength = 3600}) async {
    final storage = client.storage.from(AppConstants.storageBucket);
    try {
      return await storage.createSignedUrl(path, expiresLength);
    } catch (_) {
      return storage.getPublicUrl(path);
    }
  }

  Future<void> deleteStorageFile(String path) async {
    final storage = client.storage.from(AppConstants.storageBucket);
    await storage.remove([path]);
  }

  // --- Database Methods ---
  Future<String> createClassroom(String name) async {
    final user = client.auth.currentUser;
    if (user == null) {
      throw const PostgrestException(
        message: 'No active session found. Please sign in to create a classroom.',
        code: '401',
      );
    }

    final payload = {
      'name': name.trim(),
      'created_by': user.id,
      'created_at': DateTime.now().toIso8601String(),
    };

    debugPrint('[SupabaseService.createClassroom] Inserting classroom row: $payload');
    final response = await client.from('classrooms').insert(payload).select('id').single();
    final id = response['id'].toString();
    debugPrint('[SupabaseService.createClassroom] Created classroom ID: $id');
    return id;
  }

  Future<List<Map<String, dynamic>>> fetchClassrooms() async {
    final user = client.auth.currentUser;
    if (user == null) return [];

    try {
      final response = await client
          .from('classrooms')
          .select('*, sessions(session_date)')
          .eq('created_by', user.id)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('[SupabaseService.fetchClassrooms] Error fetching classrooms with sessions join ($e), falling back to raw select');
      final raw = await client
          .from('classrooms')
          .select()
          .eq('created_by', user.id)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(raw);
    }
  }

  Future<void> deleteClassroom(String classroomId) async {
    // 1. Fetch all session IDs belonging to this classroom
    final sessionRows = await client
        .from('sessions')
        .select('id')
        .eq('classroom_id', classroomId);

    final sessionIds = (sessionRows as List)
        .map((row) => row['id'].toString())
        .toList();

    if (sessionIds.isNotEmpty) {
      // 2. Delete session_students for these sessions
      await client
          .from('session_students')
          .delete()
          .filter('session_id', 'in', sessionIds);

      // 3. Delete exports for these sessions
      try {
        await client
            .from('exports')
            .delete()
            .filter('session_id', 'in', sessionIds);
      } catch (e) {
        debugPrint('[SupabaseService.deleteClassroom] Ignore exports delete error: $e');
      }

      // 4. Delete sessions for this classroom
      await client
          .from('sessions')
          .delete()
          .eq('classroom_id', classroomId);
    }

    // 5. Delete students_master for this classroom
    try {
      await client
          .from('students_master')
          .delete()
          .eq('classroom_id', classroomId);
    } catch (e) {
      debugPrint('[SupabaseService.deleteClassroom] Ignore students_master delete error: $e');
    }

    // 6. Delete classroom row itself
    await client
        .from('classrooms')
        .delete()
        .eq('id', classroomId);
  }

  Future<List<Map<String, dynamic>>> fetchSessionsForClassroom(String classroomId) async {
    final response = await client
        .from('sessions')
        .select('*, exports(total_students), session_students(id)')
        .eq('classroom_id', classroomId)
        .order('session_date', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  Future<String> createSession({
    required String classroomId,
    required DateTime sessionDate,
    String status = 'in_progress',
  }) async {
    // 1. Refresh auth session to ensure JWT token is active for Postgres RLS check
    try {
      await client.auth.refreshSession();
    } catch (_) {}

    final user = client.auth.currentUser;
    final session = client.auth.currentSession;

    debugPrint('[SupabaseService.createSession] user ID: ${user?.id}');
    debugPrint('[SupabaseService.createSession] classroomId: "$classroomId"');
    debugPrint('[SupabaseService.createSession] session token exists: ${session?.accessToken != null}');

    if (user == null || session == null) {
      throw const PostgrestException(
        message: 'No active authentication session found. Please sign in again before starting an attendance session.',
        code: '401',
      );
    }

    final payload = {
      if (classroomId.isNotEmpty) 'classroom_id': classroomId,
      'session_date': sessionDate.toIso8601String(),
      'status': status,
      'created_by': user.id,
    };

    debugPrint('[SupabaseService.createSession] Payload Sent to Postgres: $payload');
    try {
      final response = await client.from('sessions').insert(payload).select('id').single();
      final realSessionId = response['id'].toString();
      debugPrint('[SupabaseService.createSession] Successfully created session row with ID: $realSessionId');
      return realSessionId;
    } on PostgrestException catch (e) {
      debugPrint('[SupabaseService.createSession] PostgrestException caught: code=${e.code}, details=${e.details}, message=${e.message}');
      if (e.code == '42501' || e.message.toLowerCase().contains('row-level security')) {
        // Fallback: insert without classroom_id if RLS policy on sessions table rejects classroom_id
        try {
          final fallbackPayload = {
            'session_date': sessionDate.toIso8601String(),
            'status': status,
            'created_by': user.id,
          };
          debugPrint('[SupabaseService.createSession] Retrying with fallback payload: $fallbackPayload');
          final response = await client.from('sessions').insert(fallbackPayload).select('id').single();
          return response['id'].toString();
        } catch (fallbackError) {
          debugPrint('[SupabaseService.createSession] Fallback failed: $fallbackError');
          rethrow;
        }
      }
      rethrow;
    }
  }



  Future<void> completeSession(String sessionId) async {
    await client.from('sessions').update({
      'status': 'completed',
    }).eq('id', sessionId);
  }

  Future<void> updateStudentRemark({
    required String sessionId,
    required String prn,
    required String remark,
    required DateTime calledAt,
  }) async {
    await client.from('session_students').update({
      'status': 'done',
      'remark': remark,
      'called_at': calledAt.toIso8601String(),
    }).eq('session_id', sessionId).eq('prn', prn);
  }

  Future<void> createExportRecord({
    required String sessionId,
    required String pdfPath,
    required int totalStudents,
    required int contactedStudents,
  }) async {
    await client.from('exports').insert({
      'session_id': sessionId,
      'pdf_path': pdfPath,
      'total_students': totalStudents,
      'contacted_students': contactedStudents,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<void> deleteSession(String sessionId) async {
    // 1. Delete session_students rows
    await client.from('session_students').delete().eq('session_id', sessionId);

    // 2. Delete exports rows
    try {
      await client.from('exports').delete().eq('session_id', sessionId);
    } catch (_) {}

    // 3. Delete session row
    await client.from('sessions').delete().eq('id', sessionId);
  }

  Future<List<Student>> fetchStudentsForSession(String sessionId) async {
    final userId = currentUser?.id;
    debugPrint('[SupabaseService.fetchStudentsForSession] Fetching session_students for sessionId: "$sessionId", currentUserId: "$userId"');

    // 1. Fetch raw session_students rows directly first
    List<dynamic> response = [];
    try {
      response = await client
          .from('session_students')
          .select()
          .eq('session_id', sessionId);
      debugPrint('[SupabaseService.fetchStudentsForSession] Found ${response.length} session_students rows in DB');
    } catch (e) {
      debugPrint('[SupabaseService.fetchStudentsForSession] Error querying session_students: $e');
      rethrow;
    }

    if (response.isEmpty) {
      debugPrint('[SupabaseService.fetchStudentsForSession] WARNING: session_students query returned 0 rows for sessionId="$sessionId"');
      return [];
    }

    // 2. Fetch classroom_id from sessions table to scope master student lookup
    String? classroomId;
    try {
      final sessionRow = await client
          .from('sessions')
          .select('classroom_id')
          .eq('id', sessionId)
          .maybeSingle();
      classroomId = sessionRow?['classroom_id']?.toString();
    } catch (e) {
      debugPrint('[SupabaseService.fetchStudentsForSession] Could not fetch classroom_id for session: $e');
    }

    // 3. Fetch master students strictly for this classroom_id
    Map<String, Map<String, dynamic>> masterMap = {};
    if (classroomId != null && classroomId.isNotEmpty) {
      try {
        final masterRows = await client
            .from('students_master')
            .select()
            .eq('classroom_id', classroomId);

        debugPrint('[SupabaseService.fetchStudentsForSession] Fetched ${masterRows.length} master rows strictly for classroom_id "$classroomId"');

        for (final m in masterRows) {
          final mapObj = Map<String, dynamic>.from(m as Map);
          final p = mapObj['prn']?.toString().trim() ??
              mapObj['PRN']?.toString().trim() ??
              mapObj['roll_no']?.toString().trim() ??
              mapObj['rollNo']?.toString().trim();
          if (p != null && p.isNotEmpty) {
            masterMap[p] = mapObj;
            masterMap[p.toUpperCase()] = mapObj;
            masterMap[p.toLowerCase()] = mapObj;
            final pClean = p.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
            masterMap[pClean] = mapObj;
          }
        }
      } catch (e) {
        debugPrint('[SupabaseService.fetchStudentsForSession] Error querying students_master for classroom_id "$classroomId": $e');
      }
    }

    // 4. Diagnostic logging of table columns & master mapping
    if (response.isNotEmpty) {
      final sampleRow = Map<String, dynamic>.from(response.first as Map);
      debugPrint('[SupabaseService.fetchStudentsForSession] Sample session_students row keys: ${sampleRow.keys.toList()}');
      debugPrint('[SupabaseService.fetchStudentsForSession] Resolved classroomId for session "$sessionId": "$classroomId"');
      debugPrint('[SupabaseService.fetchStudentsForSession] Master map entries count: ${masterMap.length}');
      if (masterMap.isNotEmpty) {
        debugPrint('[SupabaseService.fetchStudentsForSession] Sample masterMap keys: ${masterMap.keys.take(5).toList()}');
        debugPrint('[SupabaseService.fetchStudentsForSession] Sample master student data: ${masterMap.values.first}');
      }
    }

    // 5. Merge master student contact details (student_phone, father_phone) into session_students models
    final list = <Student>[];
    for (final row in response) {
      final rowMap = Map<String, dynamic>.from(row as Map);
      final prnRaw = rowMap['prn']?.toString().trim() ?? '';
      final prnClean = prnRaw.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();

      final master = masterMap[prnRaw] ??
          masterMap[prnRaw.toUpperCase()] ??
          masterMap[prnRaw.toLowerCase()] ??
          masterMap[prnClean] ??
          {};

      debugPrint('[SupabaseService.fetchStudentsForSession] PRN="$prnRaw" | rowMap.name="${rowMap['name']}" | rowMap.student_phone="${rowMap['student_phone']}" | master.name="${master['name']}" | master.student_phone="${master['student_phone']}" | master.father_phone="${master['father_phone']}"');

      final merged = Map<String, dynamic>.from(rowMap);

      // Name fallback
      final mName = master['name'] ?? master['student_name'];
      if (mName != null && mName.toString().isNotEmpty) {
        merged['name'] = mName.toString();
      }

      // Student Phone fallback
      final sPhone = master['student_phone'] ??
          master['phone'] ??
          master['student_mobile'] ??
          master['mobile'] ??
          master['contact'] ??
          rowMap['student_phone'];
      if (sPhone != null && sPhone.toString().isNotEmpty) {
        merged['student_phone'] = sPhone.toString();
      }

      // Father Phone fallback
      final fPhone = master['father_phone'] ??
          master['parent_phone'] ??
          master['guardian_phone'] ??
          master['father_mobile'] ??
          master['parent_mobile'] ??
          rowMap['father_phone'];
      if (fPhone != null && fPhone.toString().isNotEmpty) {
        merged['father_phone'] = fPhone.toString();
      }

      // Email fallback
      final email = master['email'] ?? rowMap['email'];
      if (email != null && email.toString().isNotEmpty) {
        merged['email'] = email.toString();
      }

      list.add(Student.fromJson(merged));
    }

    debugPrint('[SupabaseService.fetchStudentsForSession] Successfully returned ${list.length} Student models with merged phone numbers');
    return list;
  }

  Future<List<Map<String, dynamic>>> fetchExportHistory() async {
    final response = await client
        .from('exports')
        .select()
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }
}
