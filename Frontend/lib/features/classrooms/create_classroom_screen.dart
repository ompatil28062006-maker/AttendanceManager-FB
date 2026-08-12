import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:file_picker/file_picker.dart';
import '../../core/constants.dart';
import '../../shared/providers.dart';
import '../../data/repositories/attendance_repository.dart';
import 'classroom_detail_screen.dart';
import '../auth/auth_screen.dart';

class CreateClassroomScreen extends ConsumerStatefulWidget {
  const CreateClassroomScreen({super.key});

  @override
  ConsumerState<CreateClassroomScreen> createState() => _CreateClassroomScreenState();
}

class _CreateClassroomScreenState extends ConsumerState<CreateClassroomScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  PlatformFile? _detailsFile;
  bool _isCreating = false;
  String? _errorMessage;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<Uint8List> _getFileBytes(PlatformFile file) async {
    if (file.bytes != null) return file.bytes!;
    if (file.path != null) {
      return await File(file.path!).readAsBytes();
    }
    throw Exception('Unable to read Excel file content');
  }

  Future<void> _pickExcelFile() async {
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
        _errorMessage = 'Error picking file: $e';
      });
    }
  }

  Future<void> _handleCreateClassroom() async {
    if (!_formKey.currentState!.validate()) return;
    if (_detailsFile == null) {
      setState(() {
        _errorMessage = 'Please select a master student details Excel file.';
      });
      return;
    }

    final supabaseService = ref.read(supabaseServiceProvider);
    if (supabaseService.currentSession == null) {
      setState(() {
        _errorMessage = 'Session expired. Please sign in again.';
      });
      if (mounted) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const AuthScreen()),
        );
      }
      return;
    }

    setState(() {
      _isCreating = true;
      _errorMessage = null;
    });

    try {
      final bytes = await _getFileBytes(_detailsFile!);
      final repository = ref.read(attendanceRepositoryProvider);

      final classroom = await repository.createClassroomAndUploadDetails(
        name: _nameController.text.trim(),
        fileName: _detailsFile!.name,
        fileBytes: bytes,
      );

      // Invalidate classrooms provider to refresh list
      ref.invalidate(classroomsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Classroom "${classroom.name}" created successfully!'),
            backgroundColor: AppColors.statusSuccess,
          ),
        );

        // Replace route to open ClassroomDetailScreen directly
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ClassroomDetailScreen(classroom: classroom),
          ),
        );
      }
    } on PrnConflictException catch (e) {
      if (mounted) {
        _showPrnConflictDialog(e, await _getFileBytes(_detailsFile!));
      }
    } catch (e) {
      setState(() {
        _errorMessage = getCleanErrorMessage(e, defaultMessage: 'Could not create classroom. Please check your Excel file and network connection.');
      });
    } finally {
      if (mounted) {
        setState(() {
          _isCreating = false;
        });
      }
    }
  }

  Future<void> _showPrnConflictDialog(PrnConflictException conflict, Uint8List bytes) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: const [
            Icon(Icons.warning_amber_rounded, color: AppColors.statusWarning, size: 28),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Student Reassignment Warning',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${conflict.conflictingPrns.length} student(s) in this Excel sheet already belong to a different classroom in the system:',
              style: const TextStyle(fontSize: 13, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 10),
            Container(
              constraints: const BoxConstraints(maxHeight: 120),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: SingleChildScrollView(
                child: Text(
                  conflict.conflictingPrns.join(', '),
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.amber.shade900),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Do you want to FORCE REASSIGN these students to this new classroom?',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primaryNavy),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton.icon(
            onPressed: () => Navigator.of(ctx).pop(true),
            icon: const Icon(Icons.swap_horiz, size: 18),
            label: const Text('Force Reassign'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.statusWarning,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      setState(() {
        _isCreating = true;
        _errorMessage = null;
      });

      try {
        final repository = ref.read(attendanceRepositoryProvider);
        final classroom = await repository.createClassroomAndUploadDetails(
          name: _nameController.text.trim(),
          fileName: _detailsFile!.name,
          fileBytes: bytes,
          forceReassign: true,
          existingClassroomId: conflict.classroomId,
          existingStoragePath: conflict.storagePath,
        );

        ref.invalidate(classroomsProvider);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Classroom "${classroom.name}" created with forced student reassignment!'),
              backgroundColor: AppColors.statusSuccess,
            ),
          );

          Navigator.of(context).pushReplacement(
            MaterialPageRoute(
              builder: (_) => ClassroomDetailScreen(classroom: classroom),
            ),
          );
        }
      } catch (e) {
        setState(() {
          _errorMessage = 'Failed to force reassign: $e';
        });
      } finally {
        if (mounted) {
          setState(() {
            _isCreating = false;
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text(
          'Create New Classroom',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18),
        ),
        backgroundColor: AppColors.primaryNavy,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Error Banner
              if (_errorMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.statusDanger.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.statusDanger.withValues(alpha: 0.5)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded, color: AppColors.statusDanger, size: 20),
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
                const SizedBox(height: 20),
              ],

              // Card 1: Classroom Name
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.edit_note_rounded, color: AppColors.primaryNavy),
                        SizedBox(width: 8),
                        Text(
                          '1. Classroom Details',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryNavy,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'Classroom Name',
                        hintText: 'e.g. FY Computer Science (Section A)',
                        prefixIcon: const Icon(Icons.school_outlined, color: AppColors.primaryNavy),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: AppColors.backgroundLight,
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter a classroom name';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Card 2: One-time Master Details Excel Upload
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: const [
                    BoxShadow(color: Colors.black12, blurRadius: 6, offset: Offset(0, 2)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.description_outlined, color: AppColors.primaryNavy),
                        SizedBox(width: 8),
                        Text(
                          '2. Student Details Master Excel',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryNavy,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Upload the master student list Excel file (.xlsx) containing PRN, Student Name, Student Phone, and Father Phone.',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _pickExcelFile,
                      icon: const Icon(Icons.file_upload_outlined),
                      label: Text(_detailsFile != null ? 'Change Excel File' : 'Select Excel File (.xlsx)'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primaryNavy,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        side: const BorderSide(color: AppColors.primaryNavy),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                    if (_detailsFile != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: AppColors.accentGold.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: AppColors.accentGold),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.table_chart_rounded, color: AppColors.primaryNavy, size: 20),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _detailsFile!.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: AppColors.primaryNavy,
                                ),
                              ),
                            ),
                            const Icon(Icons.check_circle_rounded, color: AppColors.statusSuccess, size: 20),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 28),

              // Submit Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isCreating ? null : _handleCreateClassroom,
                  icon: _isCreating
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Icon(Icons.check_circle_outline_rounded),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      _isCreating ? 'Creating Classroom & Parsing Excel...' : 'Create Classroom & Index Students',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryNavy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 3,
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
