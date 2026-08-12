import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants.dart';
import '../../shared/providers.dart';
import '../dashboard/dashboard_screen.dart';
import '../history/history_screen.dart';
import '../auth/auth_screen.dart';

class UploadScreen extends ConsumerStatefulWidget {
  const UploadScreen({super.key});

  @override
  ConsumerState<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends ConsumerState<UploadScreen> {
  final _batchIdController = TextEditingController(text: '2023-2027-CS');
  final _formKey = GlobalKey<FormState>();

  PlatformFile? _detailsFile;
  PlatformFile? _attendanceFile;

  int? _totalMasterClassSize;
  bool _isUploadingDetails = false;
  bool _isUploadingAttendance = false;
  String? _detailsUploadMessage;
  String? _errorMessage;

  @override
  void dispose() {
    _batchIdController.dispose();
    super.dispose();
  }

  Future<Uint8List> _getFileBytes(PlatformFile file) async {
    if (file.bytes != null) return file.bytes!;
    if (file.path != null) {
      return await File(file.path!).readAsBytes();
    }
    throw Exception('Unable to read file content');
  }

  Future<void> _pickDetailsFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
      );
      if (result != null && result.files.isNotEmpty) {
        setState(() {
          _detailsFile = result.files.first;
          _errorMessage = null;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error selecting details file: $e';
      });
    }
  }

  Future<void> _pickAttendanceFile() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf'],
      );
      if (result != null && result.files.isNotEmpty) {
        setState(() {
          _attendanceFile = result.files.first;
          _errorMessage = null;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error selecting attendance file: $e';
      });
    }
  }

  Future<void> _uploadDetailsFile() async {
    if (!_formKey.currentState!.validate()) return;
    if (_detailsFile == null) {
      setState(() => _errorMessage = 'Please select a details Excel file first');
      return;
    }

    // Safeguard Check: Check session before attempting upload
    final supabaseService = ref.read(supabaseServiceProvider);
    final session = supabaseService.currentSession;
    debugPrint('[UploadScreen._uploadDetailsFile] checking session before upload: ${session?.user.email ?? "NULL"}');

    if (session == null) {
      setState(() {
        _errorMessage = 'Session expired or invalid. Please sign in again.';
      });
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const AuthScreen()),
        );
      }
      return;
    }

    setState(() {
      _isUploadingDetails = true;
      _errorMessage = null;
      _detailsUploadMessage = null;
    });

    try {
      final bytes = await _getFileBytes(_detailsFile!);
      final repo = ref.read(attendanceRepositoryProvider);

      final classroom = await repo.createClassroomAndUploadDetails(
        name: _batchIdController.text.trim(),
        fileName: _detailsFile!.name,
        fileBytes: bytes,
      );

      setState(() {
        _totalMasterClassSize = classroom.totalStudentsCount;
        _detailsUploadMessage = 'Classroom "${classroom.name}" created & parsed successfully! (${classroom.totalStudentsCount > 0 ? "${classroom.totalStudentsCount} students indexed" : "Master details ready"})';
      });
    } on StorageException catch (e) {
      debugPrint('[UploadScreen._uploadDetailsFile] Raw StorageException: statusCode=${e.statusCode}, error=${e.error}, message=${e.message}');
      setState(() {
        _errorMessage = '[StorageException ${e.statusCode ?? "error"}]: ${e.message}';
      });
    } catch (e) {
      debugPrint('[UploadScreen._uploadDetailsFile] Raw Exception: $e');
      setState(() {
        _errorMessage = 'Details upload failed: ${e.toString().replaceAll('Exception:', '').trim()}';
      });
    } finally {
      setState(() {
        _isUploadingDetails = false;
      });
    }
  }

  Future<void> _processAttendancePdf() async {
    if (!_formKey.currentState!.validate()) return;
    if (_attendanceFile == null) {
      setState(() => _errorMessage = 'Please select an attendance PDF file first');
      return;
    }

    // Safeguard Check: Check session before attempting upload
    final supabaseService = ref.read(supabaseServiceProvider);
    final session = supabaseService.currentSession;
    debugPrint('[UploadScreen._processAttendancePdf] checking session before upload: ${session?.user.email ?? "NULL"}');

    if (session == null) {
      setState(() {
        _errorMessage = 'Session expired or invalid. Please sign in again.';
      });
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const AuthScreen()),
        );
      }
      return;
    }

    setState(() {
      _isUploadingAttendance = true;
      _errorMessage = null;
    });

    try {
      final bytes = await _getFileBytes(_attendanceFile!);
      final repo = ref.read(attendanceRepositoryProvider);
      final batchId = _batchIdController.text.trim();

      final response = await repo.createSessionAndProcessAttendance(
        classroomId: batchId,
        sessionDate: DateTime.now(),
        fileName: _attendanceFile!.name,
        fileBytes: bytes,
      );

      if (!response.success) {
        throw Exception(response.error ?? 'Failed to parse attendance PDF');
      }

      // Fetch latest persisted session_students directly from Supabase DB (Single Source of Truth)
      final studentList = await repo.fetchStudentsForSession(response.sessionId);

      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => DashboardScreen(
              batchId: batchId,
              sessionId: response.sessionId,
              students: studentList,
              totalInPdf: response.totalStudentsInPdf,
              totalBelow75: response.totalBelow75,
              unmatchedPrns: response.unmatchedPrns,
              totalMasterClassSize: _totalMasterClassSize,
              originalPdfFileName: _attendanceFile!.name,
            ),
          ),
        );
      }
    } on StorageException catch (e) {
      debugPrint('[UploadScreen._processAttendancePdf] Raw StorageException: statusCode=${e.statusCode}, error=${e.error}, message=${e.message}');
      setState(() {
        _errorMessage = '[StorageException ${e.statusCode ?? "error"}]: ${e.message}';
      });
    } on PostgrestException catch (e) {
      debugPrint('[UploadScreen._processAttendancePdf] Raw PostgrestException: code=${e.code}, details=${e.details}, message=${e.message}');
      setState(() {
        _errorMessage = '[PostgrestException ${e.code ?? "error"}]: ${e.message}';
      });
    } catch (e) {
      debugPrint('[UploadScreen._processAttendancePdf] Raw Exception: $e');
      setState(() {
        _errorMessage = 'Parsing failed: ${e.toString().replaceAll('Exception:', '').trim()}';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isUploadingAttendance = false;
        });
      }
    }
  }

  Future<void> _logout() async {
    await ref.read(authRepositoryProvider).logout();
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const AuthScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text(
          'Upload Attendance Records',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18),
        ),
        backgroundColor: AppColors.primaryNavy,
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
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Colors.white),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Batch Info Card
              Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.class_rounded, color: AppColors.primaryNavy),
                          SizedBox(width: 8),
                          Text(
                            'Batch Identifier',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _batchIdController,
                        decoration: InputDecoration(
                          hintText: 'e.g. 2023-2027-CS',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Please enter a batch ID';
                          }
                          return null;
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.statusDanger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.statusDanger),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: AppColors.statusDanger),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: AppColors.statusDanger, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // Section 1: Details Excel Upload (One-time)
              Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.table_chart_rounded, color: AppColors.primaryNavy),
                          SizedBox(width: 8),
                          Text(
                            '1. Student Master Details (Excel)',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Upload once per batch to map PRN with phone numbers & names.',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 16),

                      InkWell(
                        onTap: _pickDetailsFile,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.primaryNavyLight, width: 1.5),
                            borderRadius: BorderRadius.circular(12),
                            color: AppColors.primaryNavy.withValues(alpha: 0.04),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.upload_file, color: AppColors.primaryNavy, size: 30),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _detailsFile != null ? _detailsFile!.name : 'Tap to select Details Excel (.xlsx)',
                                  style: TextStyle(
                                    fontWeight: _detailsFile != null ? FontWeight.bold : FontWeight.normal,
                                    color: _detailsFile != null ? AppColors.textPrimary : AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      if (_detailsUploadMessage != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Text(
                            _detailsUploadMessage!,
                            style: const TextStyle(color: AppColors.statusSuccess, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                        ),

                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _isUploadingDetails ? null : _uploadDetailsFile,
                          icon: _isUploadingDetails
                              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                              : const Icon(Icons.cloud_upload_outlined),
                          label: Text(_isUploadingDetails ? 'Uploading Details...' : 'Upload Master Details'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.primaryNavy,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: const BorderSide(color: AppColors.primaryNavy),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Section 2: Session Attendance PDF Upload (Every Session)
              Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                elevation: 3,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.picture_as_pdf_rounded, color: AppColors.statusDanger),
                          SizedBox(width: 8),
                          Text(
                            '2. Session Attendance (PDF)',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Upload current session PDF report. Our AI parser extracts student attendance percentages.',
                        style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 16),

                      InkWell(
                        onTap: _pickAttendanceFile,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            border: Border.all(color: AppColors.statusDanger.withValues(alpha: 0.5), width: 1.5),
                            borderRadius: BorderRadius.circular(12),
                            color: AppColors.statusDanger.withValues(alpha: 0.04),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.picture_as_pdf, color: AppColors.statusDanger, size: 30),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  _attendanceFile != null ? _attendanceFile!.name : 'Tap to select Session PDF (.pdf)',
                                  style: TextStyle(
                                    fontWeight: _attendanceFile != null ? FontWeight.bold : FontWeight.normal,
                                    color: _attendanceFile != null ? AppColors.textPrimary : AppColors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),

                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: _isUploadingAttendance ? null : _processAttendancePdf,
                          icon: _isUploadingAttendance
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5))
                              : const Icon(Icons.analytics_rounded),
                          label: Text(
                            _isUploadingAttendance ? 'Parsing Attendance PDF...' : 'Parse & Process Attendance',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primaryNavy,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 4,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
