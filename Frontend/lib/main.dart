import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/constants.dart';
import 'data/services/supabase_service.dart';
import 'data/services/offline_storage_service.dart';
import 'shared/providers.dart';
import 'features/auth/auth_screen.dart';
import 'features/classrooms/classroom_list_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase & Hive
  await SupabaseService.initialize();
  await OfflineStorageService.initialize();

  runApp(
    const ProviderScope(
      child: AttendanceManagerApp(),
    ),
  );
}

class AttendanceManagerApp extends ConsumerWidget {
  const AttendanceManagerApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authStateProvider);
    final supabaseService = ref.watch(supabaseServiceProvider);

    final currentSession = authState.value?.session ?? supabaseService.currentSession;
    final isLoggedIn = currentSession != null;

    debugPrint('[AttendanceManagerApp] Auth State Changed: Session active = $isLoggedIn, User = ${currentSession?.user.email}');

    return MaterialApp(
      title: 'Sandip University Attendance Manager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: isLoggedIn ? const ClassroomListScreen() : const AuthScreen(),
    );
  }
}
