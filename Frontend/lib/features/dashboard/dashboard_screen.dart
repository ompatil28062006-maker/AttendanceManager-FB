import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:printing/printing.dart';
import '../../core/constants.dart';
import '../../shared/providers.dart';
import '../../data/models/student.dart';
import 'widgets/stats_header.dart';
import 'widgets/student_card.dart';
import '../history/history_screen.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  final String batchId;
  final String sessionId;
  final String? classroomId;
  final List<Student> students;
  final int totalInPdf;
  final int totalBelow75;
  final List<String> unmatchedPrns;
  final int? totalMasterClassSize;
  final String originalPdfFileName;

  const DashboardScreen({
    super.key,
    required this.batchId,
    required this.sessionId,
    this.classroomId,
    required this.students,
    required this.totalInPdf,
    required this.totalBelow75,
    required this.unmatchedPrns,
    this.totalMasterClassSize,
    required this.originalPdfFileName,
  });

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  late List<Student> _studentList;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _studentList = List.from(widget.students);
    _sortStudents();
  }

  void _sortStudents() {
    _studentList.sort((a, b) {
      // Pending first, Done at bottom
      if (a.status != b.status) {
        return a.status == 'pending' ? -1 : 1;
      }
      // Ascending order by overall percentage for pending students
      return a.overallPercent.compareTo(b.overallPercent);
    });
  }

  Future<void> _handleRemarkSubmission(int index, String remark) async {
    final student = _studentList[index];
    final repo = ref.read(attendanceRepositoryProvider);

    // Optimistic UI update
    setState(() {
      _studentList[index] = student.copyWith(
        status: 'done',
        remark: remark,
        calledAt: DateTime.now(),
      );
      _sortStudents();
    });

    try {
      await repo.submitRemark(
        sessionId: widget.sessionId,
        prn: student.prn,
        remark: remark,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Remark saved for ${student.name}'),
            backgroundColor: AppColors.statusSuccess,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Saved offline. Will sync when connectivity returns.'),
            backgroundColor: AppColors.statusWarning,
            duration: Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _exportAndCompleteSession() async {
    setState(() {
      _isExporting = true;
    });

    try {
      final repo = ref.read(attendanceRepositoryProvider);
      final pdfBytes = await repo.exportAndCompleteSession(
        batchId: widget.batchId,
        sessionId: widget.sessionId,
        students: _studentList,
        originalPdfFileName: widget.originalPdfFileName,
        totalInPdf: widget.totalInPdf,
      );

      if (widget.classroomId != null) {
        ref.invalidate(classroomSessionsProvider(widget.classroomId!));
      }

      if (mounted) {
        // Trigger share sheet / print
        await Printing.sharePdf(
          bytes: pdfBytes,
          filename: 'Attendance_Report_${widget.batchId}_${widget.sessionId}.pdf',
        );

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Session completed & report exported successfully!'),
              backgroundColor: AppColors.statusSuccess,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(getCleanErrorMessage(e, defaultMessage: 'Could not export report right now. Please try again.')),
            backgroundColor: AppColors.statusDanger,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final contactedCount = _studentList.where((s) => s.status == 'done').length;

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: Text(
          'Classroom: ${widget.batchId}',
          style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18),
        ),
        backgroundColor: AppColors.primaryNavy,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded, color: AppColors.accentGold),
            tooltip: 'Export History',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const HistoryScreen()),
              );
            },
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          StatsHeader(
            totalInPdf: widget.totalInPdf,
            totalBelow75: widget.totalBelow75,
            totalContacted: contactedCount,
            unmatchedPrns: widget.unmatchedPrns,
            totalMasterClassSize: widget.totalMasterClassSize,
          ),
          const SizedBox(height: 10),

          // Student List Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'STUDENTS NEEDING ATTENTION',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textMuted,
                    letterSpacing: 1.0,
                  ),
                ),
                Text(
                  '${_studentList.length} matched',
                  style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ),

          // Student List
          if (_studentList.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(
                child: Text('No students found below 75% threshold.'),
              ),
            )
          else
            ..._studentList.asMap().entries.map((entry) {
              final index = entry.key;
              final student = entry.value;
              return StudentCard(
                key: ValueKey(student.prn),
                student: student,
                onRemarkSubmitted: (remark) => _handleRemarkSubmission(index, remark),
              );
            }),
        ],
      ),

      // Bottom Bar with Complete & Export Session Button
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.black12)),
          boxShadow: [
            BoxShadow(
              color: Colors.black12,
              blurRadius: 10,
              offset: Offset(0, -4),
            ),
          ],
        ),
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _isExporting ? null : _exportAndCompleteSession,
            icon: _isExporting
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.check_circle_rounded),
            label: Text(
              _isExporting ? 'Exporting Report...' : 'Complete Session & Export PDF Report',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryNavy,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 3,
            ),
          ),
        ),
      ),
    );
  }
}
