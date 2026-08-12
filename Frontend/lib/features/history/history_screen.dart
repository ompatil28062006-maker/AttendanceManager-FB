import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants.dart';
import '../../shared/providers.dart';
import '../../data/models/export_record.dart';
import 'pdf_viewer_screen.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  late Future<List<ExportRecord>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  void _loadHistory() {
    final repo = ref.read(attendanceRepositoryProvider);
    _historyFuture = repo.getExportHistory();
  }

  Future<void> _openPdfViewer(ExportRecord record) async {
    try {
      final repo = ref.read(attendanceRepositoryProvider);
      final signedUrl = await repo.getSignedUrlForExport(record.pdfPath);

      if (mounted) {
        final formattedDate = DateFormat('MMM dd, yyyy - hh:mm a').format(record.createdAt);
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => PdfViewerScreen(
              pdfUrl: signedUrl,
              title: 'Export: $formattedDate',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load report PDF: $e'),
            backgroundColor: AppColors.statusDanger,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM dd, yyyy • hh:mm a');

    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        title: const Text(
          'Export History',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white, fontSize: 18),
        ),
        backgroundColor: AppColors.primaryNavy,
      ),
      body: FutureBuilder<List<ExportRecord>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryNavy),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.statusDanger, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      getCleanErrorMessage(snapshot.error, defaultMessage: 'Could not load report history right now. Please try again.'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => setState(_loadHistory),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          final records = snapshot.data ?? [];
          if (records.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.history_toggle_off_rounded, size: 64, color: AppColors.textMuted),
                  SizedBox(height: 12),
                  Text(
                    'No report exports found.',
                    style: TextStyle(fontSize: 16, color: AppColors.textMuted),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              setState(_loadHistory);
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: records.length,
              itemBuilder: (ctx, index) {
                final record = records[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppColors.cardSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.borderLight),
                    boxShadow: AppStyles.cardShadow,
                  ),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.attendanceCriticalBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.attendanceCritical.withValues(alpha: 0.3)),
                      ),
                      child: const Icon(
                        Icons.picture_as_pdf_rounded,
                        color: AppColors.attendanceCritical,
                        size: 22,
                      ),
                    ),
                    title: Text(
                      dateFormat.format(record.createdAt),
                      style: AppStyles.cardTitle,
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4.0),
                      child: Text(
                        'Total Students: ${record.totalStudents}  •  Contacted: ${record.contactedStudents}',
                        style: AppStyles.captionText,
                      ),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded, size: 20, color: AppColors.textMuted),
                    onTap: () => _openPdfViewer(record),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
