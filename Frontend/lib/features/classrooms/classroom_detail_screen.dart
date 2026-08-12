import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants.dart';
import '../../shared/providers.dart';
import '../../data/models/classroom_model.dart';
import '../../data/models/session_model.dart';
import '../sessions/new_session_screen.dart';
import '../dashboard/dashboard_screen.dart';

class ClassroomDetailScreen extends ConsumerWidget {
  final ClassroomModel classroom;

  const ClassroomDetailScreen({
    super.key,
    required this.classroom,
  });

  Future<void> _openSessionDashboard(BuildContext context, WidgetRef ref, SessionModel session) async {
    debugPrint('[ClassroomDetailScreen._openSessionDashboard] Selected session_id: ${session.id}');
    debugPrint('[ClassroomDetailScreen._openSessionDashboard] Selected classroom_id: ${classroom.id}');
    debugPrint('[ClassroomDetailScreen._openSessionDashboard] Navigation target: DashboardScreen');

    // Show loading indicator dialog while fetching session data
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(
        child: CircularProgressIndicator(color: AppColors.primaryNavy),
      ),
    );

    try {
      final repo = ref.read(attendanceRepositoryProvider);
      final studentList = await repo.fetchStudentsForSession(session.id);

      final effectiveTotalInPdf = (session.totalStudentsInPdf > 0)
          ? session.totalStudentsInPdf
          : ((classroom.totalStudentsCount > 0)
              ? classroom.totalStudentsCount
              : studentList.length);

      if (context.mounted) {
        Navigator.of(context).pop(); // Dismiss loading indicator

        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => DashboardScreen(
              batchId: classroom.name,
              sessionId: session.id,
              classroomId: classroom.id,
              students: studentList,
              totalInPdf: effectiveTotalInPdf,
              totalBelow75: studentList.where((s) => s.overallPercent < 75.0).length,
              unmatchedPrns: const [],
              totalMasterClassSize: classroom.totalStudentsCount,
              originalPdfFileName: 'session_report.pdf',
            ),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context).pop(); // Dismiss loading indicator
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(getCleanErrorMessage(e, defaultMessage: 'Could not load session details right now. Please try again.')),
            backgroundColor: AppColors.statusDanger,
          ),
        );
      }
    }
  }

  Future<void> _confirmAndDeleteSession(BuildContext context, WidgetRef ref, SessionModel session, String formattedDate) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.statusDanger),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Delete Session?',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: Text('Are you sure you want to delete the attendance session from $formattedDate?\n\nThis action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusDanger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      try {
        final repo = ref.read(attendanceRepositoryProvider);
        await repo.deleteSession(session.id);

        ref.invalidate(classroomSessionsProvider(classroom.id));

        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Session deleted successfully.'),
              backgroundColor: AppColors.statusSuccess,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(getCleanErrorMessage(e, defaultMessage: 'Could not delete session right now. Please try again.')),
              backgroundColor: AppColors.statusDanger,
            ),
          );
        }
      }
    }
  }

  Future<void> _confirmAndDeleteClassroom(BuildContext context, WidgetRef ref) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: AppColors.statusDanger),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Delete Classroom?',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        content: Text(
          'Are you sure you want to delete classroom "${classroom.name}"?\n\n'
          'This will permanently delete all indexed master student data, attendance sessions, and export records for this classroom. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusDanger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete Classroom'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(
          child: CircularProgressIndicator(color: AppColors.statusDanger),
        ),
      );

      try {
        await ref.read(attendanceRepositoryProvider).deleteClassroom(classroom.id);

        if (context.mounted) {
          Navigator.of(context).pop(); // Dismiss loading indicator
          ref.invalidate(classroomsProvider);
          Navigator.of(context).pop(); // Go back to main classroom list

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Classroom "${classroom.name}" deleted successfully.'),
              backgroundColor: AppColors.statusSuccess,
            ),
          );
        }
      } catch (e) {
        if (context.mounted) {
          Navigator.of(context).pop(); // Dismiss loading indicator
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(getCleanErrorMessage(e, defaultMessage: 'Could not delete classroom right now. Please try again.')),
              backgroundColor: AppColors.statusDanger,
            ),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessionsAsync = ref.watch(classroomSessionsProvider(classroom.id));
    final dateFormat = DateFormat('EEEE, MMM dd, yyyy');

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          classroom.name,
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18),
        ),
        backgroundColor: AppColors.primaryNavy,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            tooltip: 'Refresh Sessions',
            onPressed: () {
              ref.invalidate(classroomSessionsProvider(classroom.id));
            },
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: AppColors.statusDanger),
            tooltip: 'Delete Classroom',
            onPressed: () => _confirmAndDeleteClassroom(context, ref),
          ),
        ],
      ),
      body: Column(
        children: [
          // Classroom Top Banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              color: AppColors.primaryNavy,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(24),
                bottomRight: Radius.circular(24),
              ),
              boxShadow: [
                BoxShadow(color: Colors.black12, blurRadius: 8, offset: Offset(0, 4)),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'CLASSROOM DASHBOARD',
                            style: TextStyle(
                              color: AppColors.accentGold,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.2,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            classroom.name,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.accentGold.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.accentGold, width: 1),
                      ),
                      child: Text(
                        '${classroom.totalStudentsCount > 0 ? classroom.totalStudentsCount : "Master"} Students',
                        style: const TextStyle(
                          color: AppColors.accentGold,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.info_outline_rounded, color: Colors.white70, size: 14),
                    const SizedBox(width: 6),
                    Text(
                      'Master Excel Details Indexed & Active',
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.8), fontSize: 12),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Sessions Section Title
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'ATTENDANCE SESSIONS',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textMuted,
                    letterSpacing: 1.0,
                  ),
                ),
                Text(
                  'Dated Logs',
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),

          // Sessions List
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(classroomSessionsProvider(classroom.id));
              },
              child: sessionsAsync.when(
                data: (sessions) {
                  if (sessions.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.event_available_outlined, size: 56, color: Colors.grey.shade400),
                            const SizedBox(height: 14),
                            const Text(
                              'No Attendance Sessions Recorded',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Tap "+ Start New Session" to pick today\'s date and upload an attendance PDF for this classroom.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.textSecondary, height: 1.4),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    itemCount: sessions.length,
                    itemBuilder: (context, index) {
                      final session = sessions[index];
                      return _buildSessionCard(context, ref, session, dateFormat);
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator(color: AppColors.primaryNavy)),
                error: (err, stack) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      getCleanErrorMessage(err, defaultMessage: 'Could not load attendance sessions right now. Please check your connection and try again.'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => NewSessionScreen(classroom: classroom),
            ),
          );
        },
        backgroundColor: AppColors.primaryNavy,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded, color: AppColors.accentGold),
        label: const Text(
          'Start New Session',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  Widget _buildSessionCard(BuildContext context, WidgetRef ref, SessionModel session, DateFormat dateFormat) {
    final isCompleted = session.status == 'completed';
    final formattedDate = dateFormat.format(session.sessionDate);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: AppStyles.cardShadow,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openSessionDashboard(context, ref, session),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isCompleted
                      ? AppColors.statusDoneBg
                      : AppColors.statusPendingBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isCompleted ? Icons.check_circle_rounded : Icons.pending_actions_rounded,
                  color: isCompleted ? AppColors.statusDone : AppColors.statusPending,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      formattedDate,
                      style: AppStyles.cardTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: isCompleted ? AppColors.statusDoneBg : AppColors.statusPendingBg,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: isCompleted
                                  ? AppColors.statusDone.withValues(alpha: 0.3)
                                  : AppColors.statusPending.withValues(alpha: 0.3),
                            ),
                          ),
                          child: Text(
                            isCompleted ? 'Completed' : 'In Progress',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: isCompleted ? AppColors.statusDone : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, color: AppColors.textMuted, size: 20),
                tooltip: 'Delete Session',
                onPressed: () => _confirmAndDeleteSession(context, ref, session, formattedDate),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
