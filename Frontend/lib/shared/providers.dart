import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/models/classroom_model.dart';
import '../data/models/session_model.dart';
import '../data/services/supabase_service.dart';
import '../data/services/backend_api_service.dart';
import '../data/services/offline_storage_service.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/attendance_repository.dart';

final supabaseServiceProvider = Provider<SupabaseService>((ref) {
  return SupabaseService();
});

final backendApiServiceProvider = Provider<BackendApiService>((ref) {
  return BackendApiService();
});

final offlineStorageServiceProvider = Provider<OfflineStorageService>((ref) {
  return OfflineStorageService();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final supabaseService = ref.watch(supabaseServiceProvider);
  return AuthRepository(supabaseService);
});

final attendanceRepositoryProvider = Provider<AttendanceRepository>((ref) {
  return AttendanceRepository(
    supabaseService: ref.watch(supabaseServiceProvider),
    apiService: ref.watch(backendApiServiceProvider),
    offlineService: ref.watch(offlineStorageServiceProvider),
  );
});

final authStateProvider = StreamProvider<AuthState>((ref) {
  return Supabase.instance.client.auth.onAuthStateChange;
});

// Classroom List State Provider
final classroomsProvider = FutureProvider<List<ClassroomModel>>((ref) async {
  final repository = ref.watch(attendanceRepositoryProvider);
  return await repository.fetchClassrooms();
});

// Sessions List per Classroom Family Provider
final classroomSessionsProvider = FutureProvider.family<List<SessionModel>, String>((ref, classroomId) async {
  final repository = ref.watch(attendanceRepositoryProvider);
  return await repository.fetchSessionsForClassroom(classroomId);
});
